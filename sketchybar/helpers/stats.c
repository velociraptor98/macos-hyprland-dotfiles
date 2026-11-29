// stats — one line for the bar's CPU / temperature / memory items:
//
//   <cpu %> <temp °C or -> <memory used %>        e.g. "12 41 24"
//
// Built automatically by sketchybarrc (needs Xcode CLT):
//   clang -O2 -w -framework IOKit -framework CoreFoundation -o stats stats.c
// Run as `stats <state file>`; plugins/stats.sh calls it every few seconds.
//
// CPU: share of non-idle ticks across all cores *since the previous run*, so it
//   is current (ps's %cpu is a decaying average over up to a minute). The
//   previous tick counts live in the state file. With no usable state (first run
//   after a reload), two samples 250ms apart are taken instead.
// Temperature: average of the CPU die sensors from the IOHID event system (the
//   same source the Stats app uses; no sudo). "-" if none are found.
//   Sensor names: "PMU tdie1..N" on M2 and later (verified on M5),
//   "pACC/eACC MTR Temp Sensor*" on M1.
// Memory: 100 - kern.memorystatus_level (= memory_pressure's "free percentage").

#include <CoreFoundation/CoreFoundation.h>
#include <mach/mach.h>
#include <stdio.h>
#include <string.h>
#include <sys/sysctl.h>
#include <unistd.h>

// ── CPU ─────────────────────────────────────────────────────────────────────

typedef struct { uint32_t user, sys, idle, nice; } ticks_t;

static int read_ticks(ticks_t *t) {
  host_cpu_load_info_data_t info;
  mach_msg_type_number_t count = HOST_CPU_LOAD_INFO_COUNT;
  if (host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, (host_info_t)&info, &count) != KERN_SUCCESS)
    return 0;
  t->user = info.cpu_ticks[CPU_STATE_USER];
  t->sys = info.cpu_ticks[CPU_STATE_SYSTEM];
  t->idle = info.cpu_ticks[CPU_STATE_IDLE];
  t->nice = info.cpu_ticks[CPU_STATE_NICE];
  return 1;
}

// Busy share between two samples, 0-100, or -1 if no time passed.
// Unsigned 32-bit subtraction stays correct when a counter wraps.
static int usage(const ticks_t *a, const ticks_t *b) {
  uint32_t busy = (b->user - a->user) + (b->sys - a->sys) + (b->nice - a->nice);
  uint32_t total = busy + (b->idle - a->idle);
  if (total == 0) return -1;
  return (int)((busy * 100ULL + total / 2) / total);
}

static int cpu_percent(const char *state) {
  ticks_t prev, now;
  int have_prev = 0, pct = -1;

  if (state) {
    FILE *f = fopen(state, "r");
    if (f) {
      have_prev = fscanf(f, "%u %u %u %u", &prev.user, &prev.sys, &prev.idle, &prev.nice) == 4;
      fclose(f);
    }
  }
  if (!read_ticks(&now)) return -1;
  if (have_prev) pct = usage(&prev, &now);
  if (pct < 0) {  // no state, or ran twice within one tick
    prev = now;
    usleep(250000);
    if (!read_ticks(&now)) return -1;
    pct = usage(&prev, &now);
  }

  if (state) {
    FILE *f = fopen(state, "w");
    if (f) {
      fprintf(f, "%u %u %u %u\n", now.user, now.sys, now.idle, now.nice);
      fclose(f);
    }
  }
  return pct < 0 ? 0 : pct > 100 ? 100 : pct;
}

// ── Temperature ─────────────────────────────────────────────────────────────

typedef struct __IOHIDEvent *IOHIDEventRef;
typedef struct __IOHIDServiceClient *IOHIDServiceClientRef;
typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;

IOHIDEventSystemClientRef IOHIDEventSystemClientCreate(CFAllocatorRef);
int IOHIDEventSystemClientSetMatching(IOHIDEventSystemClientRef, CFDictionaryRef);
CFArrayRef IOHIDEventSystemClientCopyServices(IOHIDEventSystemClientRef);
IOHIDEventRef IOHIDServiceClientCopyEvent(IOHIDServiceClientRef, int64_t, int32_t, int64_t);
CFTypeRef IOHIDServiceClientCopyProperty(IOHIDServiceClientRef, CFStringRef);
double IOHIDEventGetFloatValue(IOHIDEventRef, int32_t);

#define kIOHIDEventTypeTemperature 15
#define kTemperatureField (kIOHIDEventTypeTemperature << 16)

static int is_cpu_sensor(const char *name) {
  return strncmp(name, "PMU tdie", 8) == 0 || strstr(name, "ACC MTR Temp") != NULL;
}

// Average CPU die temperature in °C, or -1 if unavailable.
static int cpu_temp(void) {
  int page = 0xff00, use = 5;  // AppleVendor / TemperatureSensor
  CFNumberRef p = CFNumberCreate(NULL, kCFNumberIntType, &page);
  CFNumberRef u = CFNumberCreate(NULL, kCFNumberIntType, &use);
  const void *keys[] = {CFSTR("PrimaryUsagePage"), CFSTR("PrimaryUsage")};
  const void *vals[] = {p, u};
  CFDictionaryRef match = CFDictionaryCreate(NULL, keys, vals, 2, &kCFTypeDictionaryKeyCallBacks,
                                             &kCFTypeDictionaryValueCallBacks);
  CFRelease(p);
  CFRelease(u);

  IOHIDEventSystemClientRef client = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
  if (!client) {
    CFRelease(match);
    return -1;
  }
  IOHIDEventSystemClientSetMatching(client, match);
  CFRelease(match);
  CFArrayRef services = IOHIDEventSystemClientCopyServices(client);
  if (!services) {
    CFRelease(client);
    return -1;
  }

  double sum = 0;
  int n = 0;
  for (CFIndex i = 0; i < CFArrayGetCount(services); i++) {
    IOHIDServiceClientRef sc = (IOHIDServiceClientRef)CFArrayGetValueAtIndex(services, i);
    CFStringRef name = IOHIDServiceClientCopyProperty(sc, CFSTR("Product"));
    if (!name) continue;
    char buf[128];
    int ok = CFStringGetCString(name, buf, sizeof buf, kCFStringEncodingUTF8) && is_cpu_sensor(buf);
    CFRelease(name);
    if (!ok) continue;

    IOHIDEventRef ev = IOHIDServiceClientCopyEvent(sc, kIOHIDEventTypeTemperature, 0, 0);
    if (!ev) continue;
    double t = IOHIDEventGetFloatValue(ev, kTemperatureField);
    CFRelease(ev);
    if (t > 0 && t < 150) { sum += t; n++; }  // skip unplugged/garbage readings
  }
  CFRelease(services);
  CFRelease(client);
  return n ? (int)(sum / n + 0.5) : -1;
}

// ── Memory ──────────────────────────────────────────────────────────────────

static int mem_used(void) {
  int level = 0;
  size_t len = sizeof level;
  if (sysctlbyname("kern.memorystatus_level", &level, &len, NULL, 0) != 0 || level < 0 || level > 100)
    return -1;
  return 100 - level;
}

int main(int argc, char **argv) {
  int cpu = cpu_percent(argc > 1 ? argv[1] : NULL);
  int temp = cpu_temp();
  int mem = mem_used();

  printf("%d ", cpu);
  if (temp >= 0) printf("%d ", temp); else printf("- ");
  printf("%d\n", mem);
  return 0;
}
