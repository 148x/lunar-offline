package lunaraccfix.agent;

import java.nio.charset.StandardCharsets;
import java.util.UUID;

/** Offline identity used by the patched Lunar account and auth payload classes. */
public final class OfflineAuth {
    private OfflineAuth() {
    }

    public static String username() {
        String value = System.getProperty("lunar.offline.username");
        if (value == null || value.trim().isEmpty()) {
            value = "offline";
        }
        return value.trim();
    }

    public static String offlineUuidString() {
        return offlineUuid().toString().replace("-", "");
    }

    public static UUID offlineUuid() {
        return UUID.nameUUIDFromBytes(("OfflinePlayer:" + username()).getBytes(StandardCharsets.UTF_8));
    }
}
