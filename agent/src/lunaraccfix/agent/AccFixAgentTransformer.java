package lunaraccfix.agent;

import java.security.ProtectionDomain;
import org.objectweb.asm.ClassReader;
import org.objectweb.asm.ClassWriter;
import org.objectweb.asm.Opcodes;
import org.objectweb.asm.tree.ClassNode;
import org.objectweb.asm.tree.InsnNode;
import org.objectweb.asm.tree.LdcInsnNode;
import org.objectweb.asm.tree.MethodInsnNode;
import org.objectweb.asm.tree.MethodNode;

public class AccFixAgentTransformer implements java.lang.instrument.ClassFileTransformer {
    private static final String ACCOUNT = "com/moonsworth/lunar/client/fezrnkshcocqyz/aslpscklzmktov/xtzdrikyhabogn";
    private static final String PAYLOAD = "com/moonsworth/lunar/client/fezrnkshcocqyz/ptqluowbnpxkso/ymdirrspcitexb$tuegjxmbfauouv";

    public byte[] transform(ClassLoader loader, String className, Class<?> classBeingRedefined,
                            ProtectionDomain protectionDomain, byte[] classfileBuffer) {
        if (classfileBuffer == null || className == null) {
            return null;
        }
        String norm = className.replace('.', '/');
        try {
            if (ACCOUNT.equals(norm)) {
                return patchAccount(classfileBuffer);
            }
            if (PAYLOAD.equals(norm)) {
                return patchPayload(classfileBuffer);
            }
            // Never log or load classes here: class loading inside transform can deadlock startup.
        } catch (Throwable ignored) {
            // Keep transformer failures from interrupting class loading.
        }
        return null;
    }

    private byte[] patchAccount(byte[] basicClass) {
        ClassReader cr = new ClassReader(basicClass);
        ClassNode cn = new ClassNode();
        cr.accept(cn, 0);
        boolean changed = false;
        for (MethodNode mn : cn.methods) {
            if (mn.name.equals("oimakbrswjujru") && mn.desc.equals("()Ljava/lang/String;")) {
                mn.instructions.clear();
                if (mn.tryCatchBlocks != null) mn.tryCatchBlocks.clear();
                if (mn.localVariables != null) mn.localVariables.clear();
                mn.instructions.add(new LdcInsnNode(OfflineAuth.username()));
                mn.instructions.add(new InsnNode(Opcodes.ARETURN));
                mn.maxStack = 1;
                mn.maxLocals = 1;
                changed = true;
            } else if (mn.name.equals("bhfpqtnjmqmcjh") && mn.desc.equals("()Ljava/time/Instant;")) {
                mn.instructions.clear();
                if (mn.tryCatchBlocks != null) mn.tryCatchBlocks.clear();
                if (mn.localVariables != null) mn.localVariables.clear();
                mn.instructions.add(new MethodInsnNode(Opcodes.INVOKESTATIC, "java/time/Instant", "now",
                        "()Ljava/time/Instant;", false));
                mn.instructions.add(new LdcInsnNode(Long.valueOf(86400L)));
                mn.instructions.add(new MethodInsnNode(Opcodes.INVOKEVIRTUAL, "java/time/Instant", "plusSeconds",
                        "(J)Ljava/time/Instant;", false));
                mn.instructions.add(new InsnNode(Opcodes.ARETURN));
                mn.maxStack = 3;
                mn.maxLocals = 1;
                changed = true;
            }
        }
        if (!changed) return null;
        ClassWriter cw = new ClassWriter(0);
        cn.accept(cw);
        return cw.toByteArray();
    }

    private byte[] patchPayload(byte[] basicClass) {
        ClassReader cr = new ClassReader(basicClass);
        ClassNode cn = new ClassNode();
        cr.accept(cn, 0);
        boolean changed = false;
        for (MethodNode mn : cn.methods) {
            if (mn.name.equals("tusrhqbywsiopv") && mn.desc.equals("()Ljava/util/Optional;")) {
                mn.instructions.clear();
                if (mn.tryCatchBlocks != null) mn.tryCatchBlocks.clear();
                if (mn.localVariables != null) mn.localVariables.clear();
                mn.instructions.add(new LdcInsnNode(OfflineAuth.offlineUuidString()));
                mn.instructions.add(new MethodInsnNode(Opcodes.INVOKESTATIC, "java/util/Optional", "of",
                        "(Ljava/lang/Object;)Ljava/util/Optional;", false));
                mn.instructions.add(new InsnNode(Opcodes.ARETURN));
                mn.maxStack = 1;
                mn.maxLocals = 1;
                changed = true;
            }
        }
        if (!changed) return null;
        ClassWriter cw = new ClassWriter(0);
        cn.accept(cw);
        return cw.toByteArray();
    }
}
