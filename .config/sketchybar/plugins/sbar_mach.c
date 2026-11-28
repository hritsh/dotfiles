// Send a command to SketchyBar over its mach port, the way its own CLI and SbarLua do, so a
// resident helper can update the bar without spawning a `sketchybar` process per update.
#include "sbar_mach.h"
#include <servers/bootstrap.h>
#include <mach/mach.h>
#include <string.h>

struct sbar_message {
    mach_msg_header_t header;
    mach_msg_size_t descriptor_count;
    mach_msg_ool_descriptor_t descriptor;
};

struct sbar_reply {
    struct sbar_message message;
    mach_msg_trailer_t trailer;
};

static mach_port_t bar_port = MACH_PORT_NULL;
static mach_port_t reply_port = MACH_PORT_NULL;

static mach_port_t lookup(void) {
    mach_port_t bootstrap, port = MACH_PORT_NULL;
    if (task_get_special_port(mach_task_self(), TASK_BOOTSTRAP_PORT, &bootstrap) != KERN_SUCCESS) return MACH_PORT_NULL;
    if (bootstrap_look_up(bootstrap, "git.felix.sketchybar", &port) != KERN_SUCCESS) port = MACH_PORT_NULL;
    mach_port_deallocate(mach_task_self(), bootstrap);
    return port;
}

static int send_once(const char *message, uint32_t length) {
    if (bar_port == MACH_PORT_NULL && (bar_port = lookup()) == MACH_PORT_NULL) return -1;
    if (reply_port == MACH_PORT_NULL) {
        if (mach_port_allocate(mach_task_self(), MACH_PORT_RIGHT_RECEIVE, &reply_port) != KERN_SUCCESS) return -1;
        mach_port_insert_right(mach_task_self(), reply_port, reply_port, MACH_MSG_TYPE_MAKE_SEND);
    }
    struct sbar_message msg = {0};
    msg.header.msgh_remote_port = bar_port;
    msg.header.msgh_local_port = reply_port;
    msg.header.msgh_id = reply_port;
    msg.header.msgh_bits = MACH_MSGH_BITS_SET(MACH_MSG_TYPE_COPY_SEND, MACH_MSG_TYPE_MAKE_SEND, 0, MACH_MSGH_BITS_COMPLEX);
    msg.header.msgh_size = sizeof msg;
    msg.descriptor_count = 1;
    msg.descriptor.address = (void *)message;
    msg.descriptor.size = length;
    msg.descriptor.copy = MACH_MSG_VIRTUAL_COPY;
    msg.descriptor.deallocate = false;
    msg.descriptor.type = MACH_MSG_OOL_DESCRIPTOR;
    kern_return_t sent = mach_msg(&msg.header, MACH_SEND_MSG | MACH_SEND_TIMEOUT, sizeof msg, 0,
                                  MACH_PORT_NULL, 500, MACH_PORT_NULL);
    if (sent != MACH_MSG_SUCCESS) {
        // The bar restarted or went away: forget the port so the next call looks it up again.
        mach_port_deallocate(mach_task_self(), bar_port);
        bar_port = MACH_PORT_NULL;
        return -1;
    }
    // SketchyBar always answers; drain the reply so the queue never fills.
    struct sbar_reply reply = {0};
    kern_return_t got = mach_msg(&reply.message.header, MACH_RCV_MSG | MACH_RCV_TIMEOUT, 0, sizeof reply,
                                 reply_port, 500, MACH_PORT_NULL);
    if (got == MACH_MSG_SUCCESS) mach_msg_destroy(&reply.message.header);
    return 0;
}

int sbar_send(const char *message, uint32_t length) {
    return send_once(message, length) == 0 ? 0 : send_once(message, length);
}
