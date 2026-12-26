/*
 * Game-only DNS override for Linux Lunar Client.
 *
 * Loaded with LD_PRELOAD into the Minecraft JVM only. The launcher itself
 * keeps using real DNS, so its Launch data fetch and account APIs work.
 *
 * Build with:
 *   gcc -shared -fPIC -O2 -DBACKEND_IP='"127.0.0.1"' -o hostfix.so hostfix.c -ldl
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <netdb.h>
#include <string.h>
#include <strings.h>

#ifndef BACKEND_IP
#define BACKEND_IP "127.0.0.1"
#endif

typedef int (*gai_fn)(const char *, const char *, const struct addrinfo *, struct addrinfo **);
static gai_fn real_gai;
static const char *served[] = {
    "authenticator.lunarclientprod.com",
    "websocket.lunarclientprod.com",
    "api.lunarclientprod.com",
    "sessionserver.mojang.com",
};

static int is_served(const char *name) {
    if (!name) return 0;
    for (size_t i = 0; i < sizeof(served) / sizeof(served[0]); i++) {
        if (strcasecmp(name, served[i]) == 0) return 1;
    }
    return 0;
}

int getaddrinfo(const char *node, const char *service,
                const struct addrinfo *hints, struct addrinfo **res) {
    if (!real_gai) real_gai = (gai_fn)dlsym(RTLD_NEXT, "getaddrinfo");
    if (is_served(node)) {
        struct addrinfo h;
        if (hints) h = *hints;
        else memset(&h, 0, sizeof(h));
        h.ai_family = AF_INET;
        return real_gai(BACKEND_IP, service, &h, res);
    }
    return real_gai(node, service, hints, res);
}
