package lunaraccfix.agent;

import java.lang.instrument.Instrumentation;

public class AccFixAgent {
    public static void premain(String args, Instrumentation inst) {
        if (args != null && !args.trim().isEmpty() && System.getProperty("lunar.offline.username") == null) {
            String username = args.trim();
            if (username.startsWith("username=")) {
                username = username.substring("username=".length());
            }
            if (!username.isEmpty()) {
                System.setProperty("lunar.offline.username", username);
            }
        }
        inst.addTransformer(new AccFixAgentTransformer());
    }
}
