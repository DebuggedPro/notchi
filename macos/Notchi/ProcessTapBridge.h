#ifndef ProcessTapBridge_h
#define ProcessTapBridge_h

#include <stdint.h>

int NotchiProcessTapSupported(void);
int NotchiCreateProcessTap(int32_t pid, int mute_when_tapped, uint32_t *out_tap_id, char *uid_buf, int uid_len);
void NotchiDestroyProcessTap(uint32_t tap_id);

#endif
