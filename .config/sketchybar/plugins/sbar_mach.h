#include <stdint.h>

/// Sends one SketchyBar command: the arguments joined by NULs, then a final NUL (as the CLI does).
/// Returns 0 on success, -1 if the bar isn't reachable.
int sbar_send(const char *message, uint32_t length);
