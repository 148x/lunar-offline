import com.google.protobuf.Any;
import com.google.protobuf.ByteString;
import com.google.protobuf.Message;
import com.google.protobuf.Timestamp;
import com.lunarclient.authenticator.v1.AuthSuccessMessage;
import com.lunarclient.authenticator.v1.ClientboundWebSocketMessage;
import com.lunarclient.authenticator.v1.EncryptionRequestMessage;
import com.lunarclient.authenticator.v1.EncryptionResponseMessage;
import com.lunarclient.common.v1.Color;
import com.lunarclient.common.v1.Direction;
import com.lunarclient.common.v1.InMenus;
import com.lunarclient.common.v1.InboundLocation;
import com.lunarclient.common.v1.Location;
import com.lunarclient.common.v1.PublicServer;
import com.lunarclient.common.v1.SinglePlayer;
import com.lunarclient.common.v1.Uuid;
import com.lunarclient.common.v1.UuidAndUsername;
import com.lunarclient.common.v1.Vector3f;
import com.lunarclient.websocket.badge.v1.BadgeService;
import com.lunarclient.websocket.badge.v1.EquipBadgeRequest;
import com.lunarclient.websocket.cosmetic.v2.CosmeticOwnershipVisibility;
import com.lunarclient.websocket.cosmetic.v2.CreateOutfitRequest;
import com.lunarclient.websocket.cosmetic.v2.CreateOutfitResponse;
import com.lunarclient.websocket.cosmetic.v2.DeleteOutfitRequest;
import com.lunarclient.websocket.cosmetic.v2.DeleteOutfitResponse;
import com.lunarclient.websocket.cosmetic.v2.EquippedCosmetic;
import com.lunarclient.websocket.cosmetic.v2.FavoriteCosmeticRequest;
import com.lunarclient.websocket.cosmetic.v2.LoadTabLogosRequest;
import com.lunarclient.websocket.cosmetic.v2.LoadTabLogosResponse;
import com.lunarclient.websocket.cosmetic.v2.LogoColor;
import com.lunarclient.websocket.cosmetic.v2.Outfit;
import com.lunarclient.websocket.cosmetic.v2.OutfitTree;
import com.lunarclient.websocket.cosmetic.v2.PlayerCosmeticsPushV2;
import com.lunarclient.websocket.cosmetic.v2.SelectOutfitRequest;
import com.lunarclient.websocket.cosmetic.v2.SelectOutfitResponse;
import com.lunarclient.websocket.cosmetic.v2.SetCosmeticOwnershipVisibilityRequest;
import com.lunarclient.websocket.cosmetic.v2.UnfavoriteCosmeticRequest;
import com.lunarclient.websocket.cosmetic.v2.UpdateLogoColorRequest;
import com.lunarclient.websocket.cosmetic.v2.UpdateLogoColorResponse;
import com.lunarclient.websocket.cosmetic.v2.UpdateLunarPlusColorRequest;
import com.lunarclient.websocket.cosmetic.v2.UpdateOutfitRequest;
import com.lunarclient.websocket.cosmetic.v2.UpdateOutfitResponse;
import com.lunarclient.websocket.emote.v1.EquippedEmote;
import com.lunarclient.websocket.emote.v1.GetJamPlaybackRequest;
import com.lunarclient.websocket.emote.v1.GetJamPlaybackResponse;
import com.lunarclient.websocket.emote.v1.JoinEmoteRequest;
import com.lunarclient.websocket.emote.v1.JoinEmoteResponse;
import com.lunarclient.websocket.emote.v1.SharedEmoteCompletePush;
import com.lunarclient.websocket.emote.v1.StopEmotePush;
import com.lunarclient.websocket.emote.v1.UseEmotePush;
import com.lunarclient.websocket.emote.v1.UseEmoteRequest;
import com.lunarclient.websocket.emote.v1.UseEmoteResponse;
import com.lunarclient.websocket.friend.v1.AcceptFriendRequestRequest;
import com.lunarclient.websocket.friend.v1.AcceptFriendRequestResponse;
import com.lunarclient.websocket.friend.v1.AddFriendPinRequest;
import com.lunarclient.websocket.friend.v1.BroadcastLocationChangeRequest;
import com.lunarclient.websocket.friend.v1.BroadcastLocationChangeResponse;
import com.lunarclient.websocket.friend.v1.BroadcastStatusChangeRequest;
import com.lunarclient.websocket.friend.v1.BroadcastStatusChangeResponse;
import com.lunarclient.websocket.friend.v1.CancelFriendRequestRequest;
import com.lunarclient.websocket.friend.v1.CancelFriendRequestResponse;
import com.lunarclient.websocket.friend.v1.CountryFlagVisibility;
import com.lunarclient.websocket.friend.v1.DenyFriendRequestRequest;
import com.lunarclient.websocket.friend.v1.DenyFriendRequestResponse;
import com.lunarclient.websocket.friend.v1.FriendRequest;
import com.lunarclient.websocket.friend.v1.FriendRequestAcceptedPush;
import com.lunarclient.websocket.friend.v1.FriendRequestCanceledPush;
import com.lunarclient.websocket.friend.v1.FriendRequestDeniedPush;
import com.lunarclient.websocket.friend.v1.FriendRequestReceivedPush;
import com.lunarclient.websocket.friend.v1.FriendRemovedYouPush;
import com.lunarclient.websocket.friend.v1.FriendStatusPush;
import com.lunarclient.websocket.friend.v1.LastSeenVisibility;
import com.lunarclient.websocket.friend.v1.OfflineFriend;
import com.lunarclient.websocket.friend.v1.OnlineFriend;
import com.lunarclient.websocket.friend.v1.OnlineFriendStatus;
import com.lunarclient.websocket.friend.v1.RemoveFriendPinRequest;
import com.lunarclient.websocket.friend.v1.RemoveFriendRequest;
import com.lunarclient.websocket.friend.v1.RemoveFriendResponse;
import com.lunarclient.websocket.friend.v1.SendFriendRequestRequest;
import com.lunarclient.websocket.friend.v1.SendFriendRequestResponse;
import com.lunarclient.websocket.friend.v1.SetCountryFlagVisibilityRequest;
import com.lunarclient.websocket.friend.v1.SetLastSeenVisibilityRequest;
import com.lunarclient.websocket.friend.v1.ToggleFriendRequestsRequest;
import com.lunarclient.websocket.handshake.v1.Handshake;
import com.lunarclient.websocket.protocol.v1.ServerboundWebSocketMessage;
import com.lunarclient.websocket.protocol.v1.WebSocketRpcResponse;
import com.lunarclient.websocket.spray.v1.EquippedSpray;
import com.lunarclient.websocket.spray.v1.RemoveSprayPush;
import com.lunarclient.websocket.spray.v1.RemoveSprayRequest;
import com.lunarclient.websocket.spray.v1.UseSprayPush;
import com.lunarclient.websocket.spray.v1.UseSprayRequest;
import com.lunarclient.websocket.spray.v1.UseSprayResponse;
import com.lunarclient.websocket.subscription.v1.SubscribeV2Request;
import com.lunarclient.websocket.subscription.v1.SubscribeV2Response;
import com.lunarclient.websocket.subscription.v1.UnsubscribeRequest;
import com.lunarclient.websocket.cosmetic.v2.LoginResponse;
import java.io.BufferedInputStream;
import java.io.ByteArrayOutputStream;
import java.io.EOFException;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.PrintStream;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.atomic.AtomicBoolean;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import javax.net.ssl.KeyManagerFactory;
import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLServerSocket;

/**
 * Public-host fake Lunar backend for two or more offline clients.
 *
 * <p>Usage: {@code LunarFake <port> <server.p12> <password> [record file] [bind address]}.
 * Binds to all interfaces by default. Answers Lunar auth, Mojang session join, and the
 * websocket RPCs needed for cosmetics, badges, emotes, sprays, and subscriptions.
 */
public final class LunarFake {
    private static final String AUTHENTICATOR = "authenticator.lunarclientprod.com";
    private static final String WEBSOCKET = "websocket.lunarclientprod.com";
    private static final String SESSION = "sessionserver.mojang.com";
    private static final String WEBSOCKET_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
    private static final String RANK_NAME = "Lunar+";
    private static final long JWT_EXPIRY = 2_000_000_000L;

    private static final SecureRandom RANDOM = new SecureRandom();
    private static final Object FRIEND_LOCK = new Object();
    private static final Map<UUID, PlayerState> PLAYERS = new ConcurrentHashMap<>();
    private static final List<Connection> CONNECTIONS = new CopyOnWriteArrayList<>();
    private static final List<Integer> LOGO_COLORS = Arrays.asList(
            0xFFFFFF, 0x000000, 0xFF5555, 0xFFAA00, 0xFFFF55, 0x55FF55, 0x55FFFF, 0x5555FF, 0xFF55FF);
    private static final List<Integer> PLUS_COLORS = Arrays.asList(
            0xFFFFFF, 0xFF55FF, 0x55FFFF, 0x55FF55, 0xFFFF55, 0xFFAA00, 0xFF5555);
    private static Path record;

    private LunarFake() {
    }

    public static void main(String[] args) throws Exception {
        if (args.length < 3 || args.length > 5) {
            System.err.println("usage: LunarFake <port> <server.p12> <password> [record file] [bind address]");
            System.exit(2);
        }
        int port = Integer.parseInt(args[0]);
        char[] password = args[2].toCharArray();
        if (args.length >= 4 && !args[3].isEmpty() && !"-".equals(args[3])) {
            record = Path.of(args[3]);
            Files.write(record, new byte[0]);
        }
        String bindAddress = args.length >= 5 ? args[4] : "0.0.0.0";

        KeyStore keys = KeyStore.getInstance("PKCS12");
        try (InputStream in = new FileInputStream(args[1])) {
            keys.load(in, password);
        }
        KeyManagerFactory managers = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
        managers.init(keys, password);
        SSLContext tls = SSLContext.getInstance("TLS");
        tls.init(managers.getKeyManagers(), null, null);

        SSLServerSocket server = (SSLServerSocket) tls.getServerSocketFactory().createServerSocket();
        server.setReuseAddress(true);
        server.bind(new InetSocketAddress(InetAddress.getByName(bindAddress), port));
        System.out.println("LunarFake listening on " + bindAddress + ":" + port);
        System.out.flush();
        while (true) {
            Socket socket = server.accept();
            Thread thread = new Thread(() -> serve(socket), "LunarFake " + socket.getPort());
            thread.setDaemon(true);
            thread.start();
        }
    }

    private static void serve(Socket socket) {
        try (Socket s = socket) {
            InputStream in = new BufferedInputStream(s.getInputStream());
            OutputStream out = s.getOutputStream();
            String[] request = readLine(in).split(" ");
            if (request.length < 2) {
                return;
            }
            Map<String, String> headers = new LinkedHashMap<>();
            for (String line = readLine(in); !line.isEmpty(); line = readLine(in)) {
                int colon = line.indexOf(':');
                if (colon > 0) {
                    headers.put(line.substring(0, colon).trim().toLowerCase(Locale.ROOT), line.substring(colon + 1).trim());
                }
            }
            String host = headers.getOrDefault("host", "").replaceFirst(":\\d+$", "").toLowerCase(Locale.ROOT);
            String method = request[0];
            String path = request[1];

            if ("websocket".equalsIgnoreCase(headers.get("upgrade"))) {
                String accept = Base64.getEncoder().encodeToString(MessageDigest.getInstance("SHA-1")
                        .digest((headers.get("sec-websocket-key") + WEBSOCKET_GUID).getBytes(StandardCharsets.US_ASCII)));
                if (!host.equals(AUTHENTICATOR) && !host.equals(WEBSOCKET)) {
                    respond(out, 404, "upgrade " + method, host + path);
                    return;
                }
                out.write(("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                        + "Sec-WebSocket-Accept: " + accept + "\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
                out.flush();
                WebSocket ws = new WebSocket(in, out);
                if (host.equals(AUTHENTICATOR)) {
                    authenticate(ws);
                } else {
                    assets(ws);
                }
                return;
            }

            String length = headers.get("content-length");
            if (length != null) {
                in.readNBytes(Integer.parseInt(length));
            }
            if (host.equals(SESSION) && method.equals("POST") && path.startsWith("/session/minecraft/join")) {
                record("join");
                out.write("HTTP/1.1 204 No Content\r\nConnection: close\r\n\r\n".getBytes(StandardCharsets.US_ASCII));
                out.flush();
            } else if (host.equals(SESSION) && method.equals("GET") && path.startsWith("/session/minecraft/hasJoined")) {
                record("hasJoined");
                String body = "{}";
                out.write(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: "
                        + body.length() + "\r\nConnection: close\r\n\r\n" + body).getBytes(StandardCharsets.US_ASCII));
                out.flush();
            } else {
                respond(out, 404, method, host + path);
            }
        } catch (EOFException e) {
            // client left
        } catch (Exception e) {
            record("error " + e);
        }
    }

    private static void respond(OutputStream out, int status, String method, String target) throws IOException {
        record("http " + status + " " + method + " " + target);
        out.write(("HTTP/1.1 " + status + " Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
                .getBytes(StandardCharsets.US_ASCII));
        out.flush();
    }

    private static void authenticate(WebSocket ws) throws Exception {
        com.lunarclient.authenticator.v1.ServerboundWebSocketMessage hello =
                com.lunarclient.authenticator.v1.ServerboundWebSocketMessage.parseFrom(ws.read());
        if (!hello.hasHello()) {
            record("auth unexpected " + hello.getContentsCase());
            return;
        }
        record("auth hello");

        KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
        generator.initialize(1024);
        KeyPair pair = generator.generateKeyPair();
        byte[] nonce = new byte[4];
        RANDOM.nextBytes(nonce);
        ws.send(ClientboundWebSocketMessage.newBuilder()
                .setEncryptionRequest(EncryptionRequestMessage.newBuilder()
                        .setPublicKey(ByteString.copyFrom(pair.getPublic().getEncoded()))
                        .setRandomBytes(ByteString.copyFrom(nonce)))
                .build().toByteArray());

        com.lunarclient.authenticator.v1.ServerboundWebSocketMessage answer =
                com.lunarclient.authenticator.v1.ServerboundWebSocketMessage.parseFrom(ws.read());
        if (answer.hasEncryptionFail()) {
            record("auth fail " + answer.getEncryptionFail().getReason());
            return;
        }
        if (!answer.hasEncryptionResponse()) {
            record("auth unexpected " + answer.getContentsCase());
            return;
        }
        EncryptionResponseMessage response = answer.getEncryptionResponse();
        Cipher rsa = Cipher.getInstance("RSA/ECB/PKCS1Padding");
        rsa.init(Cipher.DECRYPT_MODE, pair.getPrivate());
        byte[] secret = rsa.doFinal(response.getSecretKey().toByteArray());
        rsa.init(Cipher.DECRYPT_MODE, pair.getPrivate());
        if (!Arrays.equals(nonce, rsa.doFinal(response.getPublicKey().toByteArray()))) {
            record("auth fail random bytes mismatch");
            return;
        }

        byte[] iv = new byte[12];
        RANDOM.nextBytes(iv);
        Cipher aes = Cipher.getInstance("AES/GCM/NoPadding");
        aes.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(secret, "AES"), new GCMParameterSpec(128, iv));
        byte[] sealed = aes.doFinal(jwt().getBytes(StandardCharsets.UTF_8));
        byte[] encrypted = new byte[iv.length + sealed.length];
        System.arraycopy(iv, 0, encrypted, 0, iv.length);
        System.arraycopy(sealed, 0, encrypted, iv.length, sealed.length);
        ws.send(ClientboundWebSocketMessage.newBuilder()
                .setAuthSuccess(AuthSuccessMessage.newBuilder().setEncryptedJwt(ByteString.copyFrom(encrypted)))
                .build().toByteArray());
        record("auth success");
        try {
            while (true) {
                ws.read();
            }
        } catch (EOFException e) {
            // closed
        }
    }

    private static String jwt() {
        Base64.Encoder url = Base64.getUrlEncoder().withoutPadding();
        return url.encodeToString("{\"alg\":\"none\",\"typ\":\"JWT\"}".getBytes(StandardCharsets.UTF_8)) + "."
                + url.encodeToString(("{\"sub\":\"offline\",\"exp\":" + JWT_EXPIRY + "}").getBytes(StandardCharsets.UTF_8))
                + ".";
    }

    private static void assets(WebSocket ws) throws Exception {
        Handshake handshake = Handshake.parseFrom(ws.read());
        UUID playerId = null;
        String username = null;
        if (handshake.hasIdentity() && handshake.getIdentity().hasPlayer()) {
            playerId = fromProtoUuid(handshake.getIdentity().getPlayer().getUuid());
            username = handshake.getIdentity().getPlayer().getUsername();
        }
        record("handshake " + (playerId == null ? "unknown" : playerId + " " + username));
        Connection connection = new Connection(ws, playerId, username);
        if (playerId != null) {
            getPlayer(playerId, username);
        }
        boolean firstConnection = playerId != null && onlineConnectionCount(playerId) == 0;
        CONNECTIONS.add(connection);
        if (playerId != null && firstConnection) {
            notifyFriendsOnline(getPlayer(playerId, username), true);
        }
        try {
            while (true) {
                ServerboundWebSocketMessage rpc = ServerboundWebSocketMessage.parseFrom(ws.read());
                connection.handle(rpc);
            }
        } catch (EOFException e) {
            record("websocket closed " + (connection.playerId == null ? "unknown" : connection.playerId));
        } catch (Exception e) {
            record("websocket error " + e);
        } finally {
            CONNECTIONS.remove(connection);
            if (connection.playerId != null) {
                cullPlayerConnections(connection.playerId);
            }
        }
    }

    private static int onlineConnectionCount(UUID id) {
        int count = 0;
        for (Connection c : CONNECTIONS) {
            if (id.equals(c.playerId)) {
                count++;
            }
        }
        return count;
    }

    private static void cullPlayerConnections(UUID id) {
        if (onlineConnectionCount(id) != 0) {
            return;
        }
        PlayerState state = PLAYERS.get(id);
        if (state == null) {
            return;
        }
        synchronized (state) {
            state.lastVisibleOnline = nowTimestamp();
        }
        notifyFriendsOffline(state);
    }

    private static PlayerState getPlayer(UUID id, String username) {
        PlayerState state = PLAYERS.computeIfAbsent(id, ignored ->
                new PlayerState(id, username == null ? id.toString() : username));
        if (username != null && !username.isEmpty()) {
            synchronized (state) {
                state.username = username;
            }
        }
        return state;
    }

    private static PlayerState findOrCreateByUsername(String raw) {
        for (PlayerState state : PLAYERS.values()) {
            synchronized (state) {
                if (state.username != null && state.username.equalsIgnoreCase(raw)) {
                    return state;
                }
            }
        }
        UUID id = UUID.nameUUIDFromBytes(("OfflinePlayer:" + raw).getBytes(StandardCharsets.UTF_8));
        return getPlayer(id, raw);
    }

    private static UuidAndUsername playerRef(PlayerState state) {
        return UuidAndUsername.newBuilder()
                .setUuid(protoUuid(state.uuid))
                .setUsername(state.username == null ? state.uuid.toString() : state.username)
                .build();
    }

    private static OnlineFriend buildOnlineFriend(PlayerState target, boolean justCameOnline, Timestamp friendsSince) {
        synchronized (target) {
            OnlineFriend.Builder b = OnlineFriend.newBuilder()
                    .setPlayer(playerRef(target))
                    .setStatus(target.friendStatus)
                    .setLocation(target.location)
                    .setJustCameOnline(justCameOnline)
                    .setLogoColor(color(target.logoColor))
                    .setPlusColor(color(target.plusColor))
                    .setRankName(RANK_NAME)
                    .setBadgeId(target.badgeId);
            if (friendsSince != null) {
                b.setFriendsSince(friendsSince);
            }
            return b.build();
        }
    }

    private static OfflineFriend buildOfflineFriend(PlayerState target, Timestamp friendsSince) {
        synchronized (target) {
            OfflineFriend.Builder b = OfflineFriend.newBuilder()
                    .setPlayer(playerRef(target))
                    .setLastVisibleOnline(target.lastVisibleOnline)
                    .setLogoColor(color(target.logoColor))
                    .setPlusColor(color(target.plusColor))
                    .setRankName(RANK_NAME)
                    .setBadgeId(target.badgeId);
            if (friendsSince != null) {
                b.setFriendsSince(friendsSince);
            }
            return b.build();
        }
    }

    private static FriendRequest buildFriendRequest(PlayerState target, Timestamp sentAt) {
        synchronized (target) {
            return FriendRequest.newBuilder()
                    .setPlayer(playerRef(target))
                    .setSentAt(sentAt == null ? nowTimestamp() : sentAt)
                    .setPlayerLogoColor(color(target.logoColor))
                    .setPlayerPlusColor(color(target.plusColor))
                    .setPlayerRankName(RANK_NAME)
                    .setPlayerBadgeId(target.badgeId)
                    .build();
        }
    }

    private static FriendRequestReceivedPush buildFriendRequestReceived(PlayerState sender) {
        synchronized (sender) {
            return FriendRequestReceivedPush.newBuilder()
                    .setSender(playerRef(sender))
                    .setSenderLogoColor(color(sender.logoColor))
                    .setSenderPlusColor(color(sender.plusColor))
                    .setSenderRankName(RANK_NAME)
                    .setSenderBadgeId(sender.badgeId)
                    .build();
        }
    }

    private static void sendToPlayer(UUID target, Message push) {
        for (Connection c : CONNECTIONS) {
            if (c.playerId == null || !c.playerId.equals(target)) {
                continue;
            }
            try {
                c.sendPush(push);
            } catch (IOException e) {
                record("send push failed " + target + ": " + e);
            }
        }
    }

    private static void notifyFriendsOnline(PlayerState state, boolean justCameOnline) {
        List<UUID> friendIds = new ArrayList<>();
        Map<UUID, Timestamp> since = new LinkedHashMap<>();
        synchronized (FRIEND_LOCK) {
            friendIds.addAll(state.friends);
            since.putAll(state.friendSince);
        }
        for (UUID friendId : friendIds) {
            if (PLAYERS.get(friendId) == null) {
                continue;
            }
            OnlineFriend online = buildOnlineFriend(state, justCameOnline, since.get(friendId));
            sendToPlayer(friendId, FriendStatusPush.newBuilder().setOnlineFriend(online).build());
        }
    }

    private static void notifyFriendsOffline(PlayerState state) {
        List<UUID> friendIds = new ArrayList<>();
        Map<UUID, Timestamp> since = new LinkedHashMap<>();
        synchronized (FRIEND_LOCK) {
            friendIds.addAll(state.friends);
            since.putAll(state.friendSince);
        }
        for (UUID friendId : friendIds) {
            if (PLAYERS.get(friendId) == null) {
                continue;
            }
            OfflineFriend offline = buildOfflineFriend(state, since.get(friendId));
            sendToPlayer(friendId, FriendStatusPush.newBuilder().setOfflineFriend(offline).build());
        }
    }

    private static Location toLocation(InboundLocation in) {
        if (in == null) {
            return Location.newBuilder().setInMenus(InMenus.getDefaultInstance()).build();
        }
        if (in.hasServer()) {
            String ip = in.getServer().getServerIp();
            return Location.newBuilder()
                    .setPublicServer(PublicServer.newBuilder().setName(ip).setPrimaryAddress(ip).build())
                    .build();
        }
        if (in.hasSinglePlayer()) {
            return Location.newBuilder().setSinglePlayer(SinglePlayer.getDefaultInstance()).build();
        }
        if (in.hasMinecraftRealms()) {
            return Location.newBuilder()
                    .setMinecraftRealms(com.lunarclient.common.v1.MinecraftRealms.getDefaultInstance()).build();
        }
        if (in.hasInLauncher()) {
            return Location.newBuilder()
                    .setInLauncher(com.lunarclient.common.v1.InLauncher.getDefaultInstance()).build();
        }
        if (in.hasInGame()) {
            return Location.newBuilder().setInGame(com.lunarclient.common.v1.InGame.getDefaultInstance()).build();
        }
        if (in.hasReplayWorld()) {
            return Location.newBuilder()
                    .setReplayWorld(com.lunarclient.common.v1.ReplayWorld.getDefaultInstance()).build();
        }
        if (in.hasRewindWorld()) {
            return Location.newBuilder()
                    .setRewindWorld(com.lunarclient.common.v1.RewindWorld.getDefaultInstance()).build();
        }
        if (in.hasHostedWorld()) {
            return Location.newBuilder()
                    .setHostedWorld(com.lunarclient.common.v1.HostedWorld.getDefaultInstance()).build();
        }
        return Location.newBuilder().setInMenus(InMenus.getDefaultInstance()).build();
    }

    private static void broadcastCosmetic(PlayerState state) {
        PlayerCosmeticsPushV2 push;
        synchronized (state) {
            push = buildCosmeticPush(state);
        }
        broadcastPush(state.uuid, push);
    }

    private static void broadcastPush(UUID actor, Message push) {
        for (Connection c : CONNECTIONS) {
            if (c.playerId == null || c.playerId.equals(actor)) {
                continue;
            }
            try {
                c.sendPush(push);
            } catch (IOException e) {
                record("send push failed " + c.playerId + ": " + e);
            }
        }
    }

    private static PlayerCosmeticsPushV2 buildCosmeticPush(PlayerState state) {
        PlayerCosmeticsPushV2.Builder b = PlayerCosmeticsPushV2.newBuilder()
                .setPlayerUuid(protoUuid(state.uuid))
                .setLogoColor(color(state.logoColor))
                .setLogoAlwaysShow(state.logoAlwaysShow)
                .setPlusColor(color(state.plusColor))
                .setBadgeId(state.badgeId)
                .addAllDefaultCosmetics(state.equippedCosmetics);
        if (state.defaultOutfitId != null) {
            b.setOutfitUuid(protoUuid(state.defaultOutfitId));
        }
        return b.build();
    }

    private static UUID fromProtoUuid(Uuid u) {
        return new UUID(u.getHigh64(), u.getLow64());
    }

    private static Uuid protoUuid(UUID u) {
        return Uuid.newBuilder().setHigh64(u.getMostSignificantBits()).setLow64(u.getLeastSignificantBits()).build();
    }

    private static Color color(int rgb) {
        return Color.newBuilder().setColor(rgb).build();
    }

    private static Timestamp nowTimestamp() {
        long ms = System.currentTimeMillis();
        return Timestamp.newBuilder().setSeconds(ms / 1000).setNanos((int) ((ms % 1000) * 1_000_000)).build();
    }

    private static synchronized void record(String event) {
        if (record != null) {
            try {
                Files.writeString(record, event + "\n", StandardCharsets.UTF_8, StandardOpenOption.APPEND);
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
        PrintStream out = System.out;
        out.println(event);
        out.flush();
    }

    private static final class ActiveEmote {
        final int emoteId;
        final int metadata;
        final String soundtrackUrl;
        final int jamId;
        final long startedAt;
        UUID partner;

        ActiveEmote(int emoteId, int metadata, String soundtrackUrl, int jamId) {
            this.emoteId = emoteId;
            this.metadata = metadata;
            this.soundtrackUrl = soundtrackUrl == null ? "" : soundtrackUrl;
            this.jamId = jamId;
            this.startedAt = System.currentTimeMillis();
        }

        int elapsedMs() {
            long elapsed = System.currentTimeMillis() - startedAt;
            return (int) Math.min(Math.max(elapsed, 0), Integer.MAX_VALUE);
        }
    }

    private static final class PlayerState {
        final UUID uuid;
        String username;
        int logoColor = 0xFFFFFF;
        boolean logoAlwaysShow = true;
        int plusColor = 0xFFFFFF;
        boolean plusHidden = false;
        int badgeId = 0;
        List<EquippedCosmetic> equippedCosmetics = new ArrayList<>();
        final Map<UUID, Outfit> outfits = new LinkedHashMap<>();
        UUID defaultOutfitId;
        final Set<Integer> favoriteCosmetics = new LinkedHashSet<>();
        CosmeticOwnershipVisibility visibility = CosmeticOwnershipVisibility.COSMETIC_OWNERSHIP_VISIBILITY_EVERYONE;
        List<EquippedEmote> equippedEmotes = new ArrayList<>();
        List<EquippedSpray> equippedSprays = new ArrayList<>();
        int maxActiveSprays = 4;
        ActiveEmote activeEmote;

        final Set<UUID> friends = new LinkedHashSet<>();
        final Map<UUID, Timestamp> friendSince = new LinkedHashMap<>();
        final Set<UUID> outboundRequests = new LinkedHashSet<>();
        final Set<UUID> inboundRequests = new LinkedHashSet<>();
        final Map<UUID, Timestamp> outboundRequestSentAt = new LinkedHashMap<>();
        final Map<UUID, Timestamp> inboundRequestSentAt = new LinkedHashMap<>();
        final Set<UUID> pinnedFriends = new LinkedHashSet<>();
        boolean allowFriendRequests = true;
        OnlineFriendStatus friendStatus = OnlineFriendStatus.ONLINE_FRIEND_STATUS_ONLINE;
        LastSeenVisibility lastSeenVisibility = LastSeenVisibility.LAST_SEEN_VISIBILITY_FRIENDS;
        CountryFlagVisibility countryFlagVisibility = CountryFlagVisibility.COUNTRY_FLAG_VISIBILITY_NOONE;
        Location location = Location.newBuilder().setInMenus(InMenus.getDefaultInstance()).build();
        Timestamp createdAt = nowTimestamp();
        Timestamp lastVisibleOnline = nowTimestamp();

        PlayerState(UUID uuid, String username) {
            this.uuid = uuid;
            this.username = username;
            Timestamp now = nowTimestamp();
            UUID outfitId = UUID.randomUUID();
            Outfit defaultOutfit = Outfit.newBuilder()
                    .setId(protoUuid(outfitId))
                    .setName("Default")
                    .setFavorite(false)
                    .setCreatedAt(now)
                    .setUpdatedAt(now)
                    .build();
            this.outfits.put(outfitId, defaultOutfit);
            this.defaultOutfitId = outfitId;
        }
    }

    private static final class Connection {
        final WebSocket ws;
        final UUID playerId;
        final String username;
        final Set<UUID> subscriptions = ConcurrentHashMap.newKeySet();
        final List<Message> pendingSelfPushes = new ArrayList<>();
        final AtomicBoolean closed = new AtomicBoolean(false);

        Connection(WebSocket ws, UUID playerId, String username) {
            this.ws = ws;
            this.playerId = playerId;
            this.username = username;
        }

        void sendPush(Message push) throws IOException {
            if (closed.get()) {
                return;
            }
            byte[] packet = com.lunarclient.websocket.protocol.v1.ClientboundWebSocketMessage.newBuilder()
                    .setPushNotification(Any.pack(push))
                    .build().toByteArray();
            ws.send(packet);
        }

        void sendRpc(ByteString requestId, Message response) throws IOException {
            WebSocketRpcResponse rpc = WebSocketRpcResponse.newBuilder()
                    .setRequestId(requestId)
                    .setOutput(response.toByteString())
                    .build();
            byte[] packet = com.lunarclient.websocket.protocol.v1.ClientboundWebSocketMessage.newBuilder()
                    .setRpcResponse(rpc)
                    .build().toByteArray();
            ws.send(packet);
        }

        void sendEmptyRpc(ByteString requestId) throws IOException {
            WebSocketRpcResponse rpc = WebSocketRpcResponse.newBuilder()
                    .setRequestId(requestId)
                    .setOutput(ByteString.EMPTY)
                    .build();
            byte[] packet = com.lunarclient.websocket.protocol.v1.ClientboundWebSocketMessage.newBuilder()
                    .setRpcResponse(rpc)
                    .build().toByteArray();
            ws.send(packet);
        }

        void handle(ServerboundWebSocketMessage rpc) {
            String service = rpc.getService();
            String method = rpc.getMethod();
            ByteString input = rpc.getInput();
            ByteString id = rpc.getRequestId();
            record("rpc " + service + " " + method);
            try {
                Message response = dispatch(service, method, input);
                if (response == null) {
                    sendEmptyRpc(id);
                } else {
                    sendRpc(id, response);
                }
                for (Message pending : pendingSelfPushes) {
                    sendPush(pending);
                }
            } catch (Throwable t) {
                record("rpc error " + service + " " + method + ": " + t);
                try {
                    sendEmptyRpc(id);
                } catch (IOException ignored) {
                }
            } finally {
                pendingSelfPushes.clear();
            }
        }

        private Message dispatch(String service, String method, ByteString input) throws Exception {
            // Protobuf service method names are capitalized (Login, UpdateOutfit, SubscribeV2, ...).
            if (method != null && !method.isEmpty()) {
                method = Character.toLowerCase(method.charAt(0)) + method.substring(1);
            }
            PlayerState state = playerId == null ? null : getPlayer(playerId, username);
            if (service.endsWith(".CosmeticService")) {
                return cosmetic(service, method, input, state);
            }
            if (service.endsWith(".BadgeService")) {
                return badge(service, method, input, state);
            }
            if (service.endsWith(".EmoteService")) {
                return emote(service, method, input, state);
            }
            if (service.endsWith(".SprayService")) {
                return spray(service, method, input, state);
            }
            if (service.endsWith(".SubscriptionService")) {
                return subscription(service, method, input, state);
            }
            if (service.endsWith(".FriendService")) {
                return friend(service, method, input, state);
            }
            // Unknown services are acknowledged with their default response.
            return null;
        }

        private Message friend(String service, String method, ByteString input, PlayerState state) throws Exception {
            if (state == null) {
                return null;
            }
            switch (method) {
                case "login": {
                    synchronized (FRIEND_LOCK) {
                        com.lunarclient.websocket.friend.v1.LoginResponse.Builder b =
                                com.lunarclient.websocket.friend.v1.LoginResponse.newBuilder()
                                        .setCurrentStatus(state.friendStatus)
                                        .setAllowFriendRequests(state.allowFriendRequests)
                                        .setLastSeenVisibility(state.lastSeenVisibility)
                                        .setCountryFlagVisibility(state.countryFlagVisibility)
                                        .setUserCreatedAt(state.createdAt);
                        for (UUID friendId : state.friends) {
                            PlayerState target = PLAYERS.get(friendId);
                            if (target == null) {
                                continue;
                            }
                            Timestamp since = state.friendSince.get(friendId);
                            if (onlineConnectionCount(friendId) > 0) {
                                b.addOnlineFriends(buildOnlineFriend(target, false, since));
                            } else {
                                b.addOfflineFriends(buildOfflineFriend(target, since));
                            }
                        }
                        for (UUID requestId : state.outboundRequests) {
                            PlayerState target = PLAYERS.get(requestId);
                            if (target != null) {
                                b.addOutboundFriendAddRequests(buildFriendRequest(target,
                                        state.outboundRequestSentAt.get(requestId)));
                            }
                        }
                        for (UUID requestId : state.inboundRequests) {
                            PlayerState sender = PLAYERS.get(requestId);
                            if (sender != null) {
                                b.addInboundFriendAddRequests(buildFriendRequest(sender,
                                        state.inboundRequestSentAt.get(requestId)));
                            }
                        }
                        for (UUID pinned : state.pinnedFriends) {
                            b.addPinnedFriends(protoUuid(pinned));
                        }
                        return b.build();
                    }
                }
                case "sendFriendRequest": {
                    SendFriendRequestRequest req = SendFriendRequestRequest.parseFrom(input);
                    String targetName = req.getTargetUsername() == null ? "" : req.getTargetUsername().trim();
                    if (!targetName.matches("[A-Za-z0-9_]{3,16}")) {
                        return SendFriendRequestResponse.newBuilder()
                                .setStatus(SendFriendRequestResponse.Status.STATUS_TARGET_INVALID_USERNAME).build();
                    }
                    PlayerState target = findOrCreateByUsername(targetName);
                    if (target.uuid.equals(state.uuid)) {
                        return SendFriendRequestResponse.newBuilder()
                                .setStatus(SendFriendRequestResponse.Status.STATUS_TARGET_IS_SENDER).build();
                    }
                    Timestamp now = nowTimestamp();
                    SendFriendRequestResponse response;
                    synchronized (FRIEND_LOCK) {
                        if (state.friends.contains(target.uuid)) {
                            return SendFriendRequestResponse.newBuilder()
                                    .setStatus(SendFriendRequestResponse.Status.STATUS_ALREADY_FRIENDS).build();
                        }
                        if (state.inboundRequests.contains(target.uuid)) {
                            return SendFriendRequestResponse.newBuilder()
                                    .setStatus(SendFriendRequestResponse.Status.STATUS_ALREADY_HAVE_INBOUND_REQUEST).build();
                        }
                        if (state.outboundRequests.contains(target.uuid)) {
                            return SendFriendRequestResponse.newBuilder()
                                    .setStatus(SendFriendRequestResponse.Status.STATUS_ALREADY_HAVE_OUTBOUND_REQUEST).build();
                        }
                        if (!target.allowFriendRequests) {
                            return SendFriendRequestResponse.newBuilder()
                                    .setStatus(SendFriendRequestResponse.Status.STATUS_TARGET_FRIEND_REQUESTS_DISABLED).build();
                        }
                        state.outboundRequests.add(target.uuid);
                        state.outboundRequestSentAt.put(target.uuid, now);
                        target.inboundRequests.add(state.uuid);
                        target.inboundRequestSentAt.put(state.uuid, now);
                        synchronized (target) {
                            response = SendFriendRequestResponse.newBuilder()
                                    .setStatus(SendFriendRequestResponse.Status.STATUS_OK)
                                    .setTarget(playerRef(target))
                                    .setTargetLogoColor(color(target.logoColor))
                                    .setTargetPlusColor(color(target.plusColor))
                                    .setTargetRankName(RANK_NAME)
                                    .setTargetBadgeId(target.badgeId)
                                    .build();
                        }
                    }
                    sendToPlayer(target.uuid, buildFriendRequestReceived(state));
                    return response;
                }
                case "acceptFriendRequest": {
                    AcceptFriendRequestRequest req = AcceptFriendRequestRequest.parseFrom(input);
                    if (!req.hasSenderUuid()) {
                        return AcceptFriendRequestResponse.newBuilder()
                                .setStatus(AcceptFriendRequestResponse.Status.STATUS_FRIEND_REQUEST_NOT_FOUND).build();
                    }
                    UUID senderId = fromProtoUuid(req.getSenderUuid());
                    PlayerState sender = PLAYERS.get(senderId);
                    Timestamp now = nowTimestamp();
                    AcceptFriendRequestResponse response;
                    synchronized (FRIEND_LOCK) {
                        if (state.friends.contains(senderId)) {
                            return AcceptFriendRequestResponse.newBuilder()
                                    .setStatus(AcceptFriendRequestResponse.Status.STATUS_ALREADY_FRIENDS).build();
                        }
                        if (!state.inboundRequests.contains(senderId) || sender == null) {
                            return AcceptFriendRequestResponse.newBuilder()
                                    .setStatus(AcceptFriendRequestResponse.Status.STATUS_FRIEND_REQUEST_NOT_FOUND).build();
                        }
                        state.inboundRequests.remove(senderId);
                        state.inboundRequestSentAt.remove(senderId);
                        sender.outboundRequests.remove(state.uuid);
                        sender.outboundRequestSentAt.remove(state.uuid);
                        state.friends.add(senderId);
                        state.friendSince.put(senderId, now);
                        sender.friends.add(state.uuid);
                        sender.friendSince.put(state.uuid, now);
                        response = AcceptFriendRequestResponse.newBuilder()
                                .setStatus(AcceptFriendRequestResponse.Status.STATUS_OK)
                                .setOfflineFriend(buildOfflineFriend(sender, now))
                                .build();
                        FriendRequestAcceptedPush accepted = FriendRequestAcceptedPush.newBuilder()
                                .setNewFriendUuid(protoUuid(state.uuid))
                                .setNewFriend(playerRef(state))
                                .build();
                        sendToPlayer(senderId, accepted);
                        OnlineFriend stateOnline = buildOnlineFriend(state, false, now);
                        sendToPlayer(senderId, FriendStatusPush.newBuilder().setOnlineFriend(stateOnline).build());
                        if (onlineConnectionCount(senderId) > 0) {
                            OnlineFriend senderOnline = buildOnlineFriend(sender, false, now);
                            pendingSelfPushes.add(FriendStatusPush.newBuilder().setOnlineFriend(senderOnline).build());
                        }
                    }
                    return response;
                }
                case "denyFriendRequest": {
                    DenyFriendRequestRequest req = DenyFriendRequestRequest.parseFrom(input);
                    if (req.hasSenderUuid()) {
                        UUID senderId = fromProtoUuid(req.getSenderUuid());
                        PlayerState sender = PLAYERS.get(senderId);
                        synchronized (FRIEND_LOCK) {
                            state.inboundRequests.remove(senderId);
                            state.inboundRequestSentAt.remove(senderId);
                            if (sender != null) {
                                sender.outboundRequests.remove(state.uuid);
                                sender.outboundRequestSentAt.remove(state.uuid);
                            }
                        }
                        if (sender != null) {
                            sendToPlayer(senderId, FriendRequestDeniedPush.newBuilder()
                                    .setDenierUuid(protoUuid(state.uuid)).build());
                        }
                    }
                    return DenyFriendRequestResponse.getDefaultInstance();
                }
                case "cancelFriendRequest": {
                    CancelFriendRequestRequest req = CancelFriendRequestRequest.parseFrom(input);
                    if (req.hasTargetUuid()) {
                        UUID targetId = fromProtoUuid(req.getTargetUuid());
                        PlayerState target = PLAYERS.get(targetId);
                        synchronized (FRIEND_LOCK) {
                            state.outboundRequests.remove(targetId);
                            state.outboundRequestSentAt.remove(targetId);
                            if (target != null) {
                                target.inboundRequests.remove(state.uuid);
                                target.inboundRequestSentAt.remove(state.uuid);
                            }
                        }
                        if (target != null) {
                            sendToPlayer(targetId, FriendRequestCanceledPush.newBuilder()
                                    .setSenderUuid(protoUuid(state.uuid)).build());
                        }
                    }
                    return CancelFriendRequestResponse.getDefaultInstance();
                }
                case "removeFriend": {
                    RemoveFriendRequest req = RemoveFriendRequest.parseFrom(input);
                    if (req.hasFriendUuid()) {
                        UUID friendId = fromProtoUuid(req.getFriendUuid());
                        PlayerState friendState = PLAYERS.get(friendId);
                        synchronized (FRIEND_LOCK) {
                            state.friends.remove(friendId);
                            state.friendSince.remove(friendId);
                            state.pinnedFriends.remove(friendId);
                            if (friendState != null) {
                                friendState.friends.remove(state.uuid);
                                friendState.friendSince.remove(state.uuid);
                                friendState.pinnedFriends.remove(state.uuid);
                            }
                        }
                        if (friendState != null) {
                            sendToPlayer(friendId, FriendRemovedYouPush.newBuilder()
                                    .setFriendUuid(protoUuid(state.uuid)).build());
                        }
                    }
                    return RemoveFriendResponse.getDefaultInstance();
                }
                case "toggleFriendRequests": {
                    ToggleFriendRequestsRequest req = ToggleFriendRequestsRequest.parseFrom(input);
                    synchronized (FRIEND_LOCK) {
                        state.allowFriendRequests = req.getAllowFriendRequests();
                    }
                    return com.lunarclient.websocket.friend.v1.ToggleFriendRequestsResponse.getDefaultInstance();
                }
                case "addFriendPin": {
                    AddFriendPinRequest req = AddFriendPinRequest.parseFrom(input);
                    if (req.hasTargetUuid()) {
                        synchronized (FRIEND_LOCK) {
                            state.pinnedFriends.add(fromProtoUuid(req.getTargetUuid()));
                        }
                    }
                    return com.lunarclient.websocket.friend.v1.AddFriendPinResponse.getDefaultInstance();
                }
                case "removeFriendPin": {
                    RemoveFriendPinRequest req = RemoveFriendPinRequest.parseFrom(input);
                    if (req.hasTargetUuid()) {
                        synchronized (FRIEND_LOCK) {
                            state.pinnedFriends.remove(fromProtoUuid(req.getTargetUuid()));
                        }
                    }
                    return com.lunarclient.websocket.friend.v1.RemoveFriendPinResponse.getDefaultInstance();
                }
                case "setLastSeenVisibility": {
                    SetLastSeenVisibilityRequest req = SetLastSeenVisibilityRequest.parseFrom(input);
                    synchronized (FRIEND_LOCK) {
                        state.lastSeenVisibility = req.getVisibility();
                    }
                    return com.lunarclient.websocket.friend.v1.SetLastSeenVisibilityResponse.getDefaultInstance();
                }
                case "setCountryFlagVisibility": {
                    SetCountryFlagVisibilityRequest req = SetCountryFlagVisibilityRequest.parseFrom(input);
                    synchronized (FRIEND_LOCK) {
                        state.countryFlagVisibility = req.getVisibility();
                    }
                    return com.lunarclient.websocket.friend.v1.SetCountryFlagVisibilityResponse.getDefaultInstance();
                }
                case "broadcastStatusChange": {
                    BroadcastStatusChangeRequest req = BroadcastStatusChangeRequest.parseFrom(input);
                    synchronized (FRIEND_LOCK) {
                        state.friendStatus = req.getNewStatus();
                    }
                    notifyFriendsOnline(state, false);
                    return BroadcastStatusChangeResponse.getDefaultInstance();
                }
                case "broadcastLocationChange": {
                    BroadcastLocationChangeRequest req = BroadcastLocationChangeRequest.parseFrom(input);
                    Location location = toLocation(req.hasNewLocation() ? req.getNewLocation() : null);
                    synchronized (FRIEND_LOCK) {
                        state.location = location;
                    }
                    notifyFriendsOnline(state, false);
                    return BroadcastLocationChangeResponse.newBuilder().setNewLocation(location).build();
                }
                case "broadcastServerKick":
                    return com.lunarclient.websocket.friend.v1.BroadcastServerKickResponse.getDefaultInstance();
                default:
                    return null;
            }
        }

        private Message cosmetic(String service, String method, ByteString input, PlayerState state) throws Exception {
            switch (method) {
                case "login": {
                    return cosmeticLogin(state);
                }
                case "createOutfit": {
                    CreateOutfitRequest req = CreateOutfitRequest.parseFrom(input);
                    synchronized (state) {
                        UUID id = UUID.randomUUID();
                        Timestamp now = nowTimestamp();
                        String name = req.getName() == null || req.getName().isEmpty() ? "Outfit" : req.getName();
                        Outfit outfit = Outfit.newBuilder()
                                .setId(protoUuid(id))
                                .setName(name)
                                .setFavorite(false)
                                .setCreatedAt(now)
                                .setUpdatedAt(now)
                                .build();
                        state.outfits.put(id, outfit);
                        return CreateOutfitResponse.newBuilder()
                                .setStatus(CreateOutfitResponse.Status.STATUS_OK)
                                .setOutfit(outfit)
                                .build();
                    }
                }
                case "updateOutfit": {
                    UpdateOutfitRequest req = UpdateOutfitRequest.parseFrom(input);
                    if (!req.hasOutfit() || !req.getOutfit().hasId()) {
                        return UpdateOutfitResponse.newBuilder()
                                .setStatus(UpdateOutfitResponse.Status.STATUS_UNSPECIFIED).build();
                    }
                    Outfit incoming = req.getOutfit();
                    UUID id = fromProtoUuid(incoming.getId());
                    synchronized (state) {
                        Outfit old = state.outfits.get(id);
                        Outfit.Builder b = incoming.toBuilder();
                        if (!incoming.hasCreatedAt() && old != null && old.hasCreatedAt()) {
                            b.setCreatedAt(old.getCreatedAt());
                        } else if (!incoming.hasCreatedAt()) {
                            b.setCreatedAt(nowTimestamp());
                        }
                        b.setUpdatedAt(nowTimestamp());
                        Outfit saved = b.build();
                        state.outfits.put(id, saved);
                        if (id.equals(state.defaultOutfitId)) {
                            state.equippedCosmetics = new ArrayList<>(saved.getCosmeticsList());
                            if (saved.hasBadgeId()) {
                                state.badgeId = Math.max(0, saved.getBadgeId());
                            }
                        }
                        UpdateOutfitResponse response = UpdateOutfitResponse.newBuilder()
                                .setStatus(UpdateOutfitResponse.Status.STATUS_OK)
                                .setOutfit(saved)
                                .build();
                        broadcastCosmetic(state);
                        return response;
                    }
                }
                case "deleteOutfit": {
                    DeleteOutfitRequest req = DeleteOutfitRequest.parseFrom(input);
                    if (req.hasOutfitId()) {
                        UUID id = fromProtoUuid(req.getOutfitId());
                        synchronized (state) {
                            if (!id.equals(state.defaultOutfitId)) {
                                state.outfits.remove(id);
                            }
                        }
                    }
                    return DeleteOutfitResponse.newBuilder()
                            .setStatus(DeleteOutfitResponse.Status.STATUS_OK).build();
                }
                case "selectOutfit": {
                    SelectOutfitRequest req = SelectOutfitRequest.parseFrom(input);
                    synchronized (state) {
                        if (req.hasOutfitTree() && req.getOutfitTree().hasDefaultOutfitId()) {
                            UUID id = fromProtoUuid(req.getOutfitTree().getDefaultOutfitId());
                            Outfit selected = state.outfits.get(id);
                            if (selected != null) {
                                state.defaultOutfitId = id;
                                state.equippedCosmetics = new ArrayList<>(selected.getCosmeticsList());
                                if (selected.hasBadgeId()) {
                                    state.badgeId = Math.max(0, selected.getBadgeId());
                                }
                            }
                        }
                        broadcastCosmetic(state);
                    }
                    return SelectOutfitResponse.newBuilder()
                            .setStatus(SelectOutfitResponse.Status.STATUS_OK).build();
                }
                case "favoriteCosmetic": {
                    FavoriteCosmeticRequest req = FavoriteCosmeticRequest.parseFrom(input);
                    synchronized (state) {
                        state.favoriteCosmetics.add(req.getCosmeticId());
                    }
                    return com.lunarclient.websocket.cosmetic.v2.FavoriteCosmeticResponse.getDefaultInstance();
                }
                case "unfavoriteCosmetic": {
                    UnfavoriteCosmeticRequest req = UnfavoriteCosmeticRequest.parseFrom(input);
                    synchronized (state) {
                        state.favoriteCosmetics.remove(req.getCosmeticId());
                    }
                    return com.lunarclient.websocket.cosmetic.v2.UnfavoriteCosmeticResponse.getDefaultInstance();
                }
                case "loadTabLogos": {
                    LoadTabLogosRequest req = LoadTabLogosRequest.parseFrom(input);
                    LoadTabLogosResponse.Builder response = LoadTabLogosResponse.newBuilder();
                    for (Uuid requested : req.getPlayerUuidsList()) {
                        UUID id = fromProtoUuid(requested);
                        PlayerState target = PLAYERS.get(id);
                        if (target == null) {
                            continue;
                        }
                        synchronized (target) {
                            response.addTabLogos(LoadTabLogosResponse.TabLogo.newBuilder()
                                    .setPlayerUuid(protoUuid(target.uuid))
                                    .setLogoColor(color(target.logoColor))
                                    .setPlusColor(color(target.plusColor))
                                    .setBadgeId(target.badgeId)
                                    .build());
                        }
                    }
                    return response.build();
                }
                case "setCosmeticOwnershipVisibility": {
                    SetCosmeticOwnershipVisibilityRequest req = SetCosmeticOwnershipVisibilityRequest.parseFrom(input);
                    synchronized (state) {
                        state.visibility = req.getVisibility();
                    }
                    return com.lunarclient.websocket.cosmetic.v2.SetCosmeticOwnershipVisibilityResponse.getDefaultInstance();
                }
                case "updateLunarPlusColor": {
                    UpdateLunarPlusColorRequest req = UpdateLunarPlusColorRequest.parseFrom(input);
                    synchronized (state) {
                        if (req.hasPlusColor()) {
                            state.plusColor = req.getPlusColor().getColor();
                        }
                        state.plusHidden = req.getPlusHidden();
                        broadcastCosmetic(state);
                    }
                    return com.lunarclient.websocket.cosmetic.v2.UpdateLunarPlusColorResponse.getDefaultInstance();
                }
                case "updateLogoColor": {
                    UpdateLogoColorRequest req = UpdateLogoColorRequest.parseFrom(input);
                    synchronized (state) {
                        if (req.hasLogoColor()) {
                            state.logoColor = req.getLogoColor().getColor();
                        }
                        broadcastCosmetic(state);
                        return UpdateLogoColorResponse.newBuilder()
                                .setStatus(UpdateLogoColorResponse.Status.STATUS_OK)
                                .setLogoColor(color(state.logoColor))
                                .build();
                    }
                }
                default:
                    return null;
            }
        }

        private Message cosmeticLogin(PlayerState state) {
            synchronized (state) {
                LoginResponse.Builder b = LoginResponse.newBuilder()
                        .setLogoColor(color(state.logoColor))
                        .setLogoAlwaysShow(state.logoAlwaysShow)
                        .setPlusColor(color(state.plusColor))
                        .setPlusHidden(state.plusHidden)
                        .setHasAllCosmeticsFlag(true)
                        .setSelectedLogoColor(color(state.logoColor))
                        .setCosmeticOwnershipVisibility(state.visibility)
                        .setRankName(RANK_NAME)
                        .setArtistTools(true)
                        .setTesterTools(true);
                for (int c : PLUS_COLORS) {
                    b.addAvailableLunarPlusColors(color(c));
                }
                String[] names = {"White", "Black", "Red", "Orange", "Yellow", "Green", "Aqua", "Blue", "Pink"};
                for (int i = 0; i < LOGO_COLORS.size(); i++) {
                    b.addAvailableLogoColors(LogoColor.newBuilder().setColor(color(LOGO_COLORS.get(i))).setName(names[i]).build());
                }
                for (int c : state.favoriteCosmetics) {
                    b.addFavoriteCosmeticIds(c);
                }
                for (Outfit outfit : state.outfits.values()) {
                    b.addOutfits(outfit);
                }
                b.setOutfitTree(OutfitTree.newBuilder()
                        .setDefaultOutfitId(protoUuid(state.defaultOutfitId))
                        .build());
                return b.build();
            }
        }

        private Message badge(String service, String method, ByteString input, PlayerState state) throws Exception {
            switch (method) {
                case "login": {
                    synchronized (state) {
                        return com.lunarclient.websocket.badge.v1.LoginResponse.newBuilder()
                                .setHasAllBadgesFlag(true)
                                .setEquippedBadgeId(state.badgeId)
                                .build();
                    }
                }
                case "equipBadge": {
                    EquipBadgeRequest req = EquipBadgeRequest.parseFrom(input);
                    synchronized (state) {
                        state.badgeId = Math.max(0, req.getBadgeId());
                        broadcastCosmetic(state);
                    }
                    return com.lunarclient.websocket.badge.v1.EquipBadgeResponse.getDefaultInstance();
                }
                default:
                    return null;
            }
        }

        private Message emote(String service, String method, ByteString input, PlayerState state) throws Exception {
            switch (method) {
                case "login": {
                    synchronized (state) {
                        return com.lunarclient.websocket.emote.v1.LoginResponse.newBuilder()
                                .setHasAllEmotesFlag(true)
                                .addAllEquippedEmotes(state.equippedEmotes)
                                .setLunarPlusFreeEmoteId(0)
                                .build();
                    }
                }
                case "useEmote": {
                    UseEmoteRequest req = UseEmoteRequest.parseFrom(input);
                    ActiveEmote active = new ActiveEmote(req.getEmoteId(), req.getEmoteMetadata(),
                            req.getEmoteSoundtrackUrl(), req.getEmoteJamId());
                    synchronized (state) {
                        state.activeEmote = active;
                    }
                    UseEmotePush push = UseEmotePush.newBuilder()
                            .setPlayerUuid(protoUuid(state.uuid))
                            .setEmoteId(req.getEmoteId())
                            .setEmoteMetadata(req.getEmoteMetadata())
                            .setEmoteSoundtrackUrl(req.getEmoteSoundtrackUrl())
                            .setEmoteJamId(req.getEmoteJamId())
                            .setElapsedMs(0)
                            .build();
                    broadcastPush(state.uuid, push);
                    return UseEmoteResponse.newBuilder()
                            .setStatus(UseEmoteResponse.Status.STATUS_OK)
                            .setEmoteId(req.getEmoteId())
                            .setEmoteMetadata(req.getEmoteMetadata())
                            .setEmoteSoundtrackUrl(req.getEmoteSoundtrackUrl())
                            .build();
                }
                case "joinEmote": {
                    JoinEmoteRequest req = JoinEmoteRequest.parseFrom(input);
                    UUID targetId = req.hasTargetUuid() ? fromProtoUuid(req.getTargetUuid()) : null;
                    PlayerState target = targetId == null ? null : PLAYERS.get(targetId);
                    if (target == null) {
                        return JoinEmoteResponse.newBuilder()
                                .setStatus(JoinEmoteResponse.Status.STATUS_NOT_JOINABLE).build();
                    }
                    ActiveEmote active;
                    synchronized (target) {
                        active = target.activeEmote;
                        if (active == null || active.emoteId != req.getEmoteId()) {
                            return JoinEmoteResponse.newBuilder()
                                    .setStatus(JoinEmoteResponse.Status.STATUS_NOT_JOINABLE).build();
                        }
                        if (active.partner != null && !active.partner.equals(state.uuid)) {
                            return JoinEmoteResponse.newBuilder()
                                    .setStatus(JoinEmoteResponse.Status.STATUS_ALREADY_TAKEN)
                                    .setLeaderUuid(protoUuid(target.uuid)).build();
                        }
                        active.partner = state.uuid;
                    }
                    int elapsed = active.elapsedMs();
                    synchronized (state) {
                        state.activeEmote = new ActiveEmote(active.emoteId, active.metadata, active.soundtrackUrl, active.jamId);
                        state.activeEmote.partner = target.uuid;
                    }
                    UseEmotePush joinedPush = UseEmotePush.newBuilder()
                            .setPlayerUuid(protoUuid(state.uuid))
                            .setEmoteId(active.emoteId)
                            .setEmoteMetadata(active.metadata)
                            .setEmoteSoundtrackUrl(active.soundtrackUrl)
                            .setEmoteJamId(active.jamId)
                            .setLeaderUuid(protoUuid(target.uuid))
                            .setElapsedMs(elapsed)
                            .build();
                    broadcastPush(state.uuid, joinedPush);
                    broadcastPush(target.uuid, joinedPush);
                    return JoinEmoteResponse.newBuilder()
                            .setStatus(JoinEmoteResponse.Status.STATUS_OK)
                            .setLeaderUuid(protoUuid(target.uuid))
                            .setEmoteId(active.emoteId)
                            .setEmoteMetadata(active.metadata)
                            .setElapsedMs(elapsed)
                            .setCompletedPose(false)
                            .build();
                }
                case "getJamPlayback": {
                    GetJamPlaybackRequest req = GetJamPlaybackRequest.parseFrom(input);
                    return GetJamPlaybackResponse.newBuilder()
                            .setUrl("")
                            .setExpiresAt(Timestamp.newBuilder().setSeconds(System.currentTimeMillis() / 1000 + 3600).build())
                            .build();
                }
                case "stopEmote": {
                    synchronized (state) {
                        state.activeEmote = null;
                    }
                    StopEmotePush push = StopEmotePush.newBuilder()
                            .setPlayerUuid(protoUuid(state.uuid)).build();
                    broadcastPush(state.uuid, push);
                    return com.lunarclient.websocket.emote.v1.StopEmoteResponse.getDefaultInstance();
                }
                case "updateEquippedEmotes": {
                    com.lunarclient.websocket.emote.v1.UpdateEquippedEmotesRequest req =
                            com.lunarclient.websocket.emote.v1.UpdateEquippedEmotesRequest.parseFrom(input);
                    synchronized (state) {
                        state.equippedEmotes = new ArrayList<>(req.getEquippedEmotesList());
                    }
                    return com.lunarclient.websocket.emote.v1.UpdateEquippedEmotesResponse.getDefaultInstance();
                }
                default:
                    return null;
            }
        }

        private Message spray(String service, String method, ByteString input, PlayerState state) throws Exception {
            switch (method) {
                case "login": {
                    synchronized (state) {
                        return com.lunarclient.websocket.spray.v1.LoginResponse.newBuilder()
                                .setHasAllSpraysFlag(true)
                                .addAllEquippedSprays(state.equippedSprays)
                                .setLunarPlusFreeSprayId(0)
                                .setMaxActiveSprays(state.maxActiveSprays)
                                .build();
                    }
                }
                case "useSpray": {
                    UseSprayRequest req = UseSprayRequest.parseFrom(input);
                    int max;
                    synchronized (state) {
                        max = state.maxActiveSprays;
                    }
                    UseSprayPush.Builder push = UseSprayPush.newBuilder()
                            .setPlayerUuid(protoUuid(state.uuid))
                            .setSprayId(req.getSprayId())
                            .setFacing(req.getFacing())
                            .setRotation(req.getRotation())
                            .setMaxActiveSprays(max);
                    if (req.hasPos()) {
                        push.setPos(req.getPos());
                    }
                    broadcastPush(state.uuid, push.build());
                    return UseSprayResponse.newBuilder()
                            .setStatus(UseSprayResponse.Status.STATUS_OK).build();
                }
                case "removeSpray": {
                    RemoveSprayRequest req = RemoveSprayRequest.parseFrom(input);
                    RemoveSprayPush.Builder push = RemoveSprayPush.newBuilder()
                            .setPlayerUuid(protoUuid(state.uuid));
                    if (req.hasPos()) {
                        push.setPos(req.getPos());
                    }
                    broadcastPush(state.uuid, push.build());
                    return com.lunarclient.websocket.spray.v1.RemoveSprayResponse.getDefaultInstance();
                }
                case "updateEquippedSprays": {
                    com.lunarclient.websocket.spray.v1.UpdateEquippedSpraysRequest req =
                            com.lunarclient.websocket.spray.v1.UpdateEquippedSpraysRequest.parseFrom(input);
                    synchronized (state) {
                        state.equippedSprays = new ArrayList<>(req.getEquippedSpraysList());
                    }
                    return com.lunarclient.websocket.spray.v1.UpdateEquippedSpraysResponse.getDefaultInstance();
                }
                default:
                    return null;
            }
        }

        private Message subscription(String service, String method, ByteString input, PlayerState state) throws Exception {
            switch (method) {
                case "subscribeV2": {
                    SubscribeV2Request req = SubscribeV2Request.parseFrom(input);
                    SubscribeV2Response.Builder response = SubscribeV2Response.newBuilder();
                    for (Uuid u : req.getTargetUuidsList()) {
                        UUID id = fromProtoUuid(u);
                        subscriptions.add(id);
                        PlayerState target = PLAYERS.get(id);
                        if (target == null) {
                            continue;
                        }
                        synchronized (target) {
                            response.addCosmeticPushes(buildCosmeticPush(target));
                            if (target.activeEmote != null) {
                                ActiveEmote e = target.activeEmote;
                                response.addEmotePushes(UseEmotePush.newBuilder()
                                        .setPlayerUuid(protoUuid(target.uuid))
                                        .setEmoteId(e.emoteId)
                                        .setEmoteMetadata(e.metadata)
                                        .setEmoteSoundtrackUrl(e.soundtrackUrl)
                                        .setEmoteJamId(e.jamId)
                                        .setElapsedMs(e.elapsedMs())
                                        .build());
                            }
                        }
                    }
                    return response.build();
                }
                case "unsubscribe": {
                    UnsubscribeRequest req = UnsubscribeRequest.parseFrom(input);
                    for (Uuid u : req.getTargetUuidsList()) {
                        subscriptions.remove(fromProtoUuid(u));
                    }
                    return com.lunarclient.websocket.subscription.v1.UnsubscribeResponse.getDefaultInstance();
                }
                default:
                    return null;
            }
        }
    }

    private static String readLine(InputStream in) throws IOException {
        ByteArrayOutputStream line = new ByteArrayOutputStream();
        for (int b = in.read(); b != '\n'; b = in.read()) {
            if (b < 0) {
                throw new EOFException();
            }
            if (b != '\r') {
                line.write(b);
            }
        }
        return line.toString(StandardCharsets.ISO_8859_1);
    }

    private static final class WebSocket {
        private final InputStream in;
        private final OutputStream out;

        WebSocket(InputStream in, OutputStream out) {
            this.in = in;
            this.out = out;
        }

        byte[] read() throws IOException {
            ByteArrayOutputStream message = new ByteArrayOutputStream();
            while (true) {
                int first = readByte();
                int second = readByte();
                int opcode = first & 0x0F;
                long length = second & 0x7F;
                if (length == 126) {
                    length = (readByte() << 8) | readByte();
                } else if (length == 127) {
                    length = 0;
                    for (int i = 0; i < 8; i++) {
                        length = (length << 8) | readByte();
                    }
                }
                byte[] mask = (second & 0x80) != 0 ? in.readNBytes(4) : null;
                byte[] payload = in.readNBytes((int) length);
                if (payload.length != length) {
                    throw new EOFException();
                }
                if (mask != null) {
                    for (int i = 0; i < payload.length; i++) {
                        payload[i] ^= mask[i & 3];
                    }
                }
                switch (opcode) {
                    case 0x8:
                        frame(0x8, payload);
                        throw new EOFException();
                    case 0x9:
                        frame(0xA, payload);
                        continue;
                    case 0xA:
                        continue;
                    default:
                        message.write(payload);
                        if ((first & 0x80) != 0) {
                            return message.toByteArray();
                        }
                }
            }
        }

        void send(byte[] payload) throws IOException {
            frame(0x2, payload);
        }

        private synchronized void frame(int opcode, byte[] payload) throws IOException {
            ByteArrayOutputStream frame = new ByteArrayOutputStream();
            frame.write(0x80 | opcode);
            if (payload.length < 126) {
                frame.write(payload.length);
            } else if (payload.length < 65536) {
                frame.write(126);
                frame.write(payload.length >>> 8);
                frame.write(payload.length);
            } else {
                frame.write(127);
                for (int i = 7; i >= 0; i--) {
                    frame.write((int) ((long) payload.length >>> (8 * i)));
                }
            }
            frame.write(payload);
            out.write(frame.toByteArray());
            out.flush();
        }

        private int readByte() throws IOException {
            int b = in.read();
            if (b < 0) {
                throw new EOFException();
            }
            return b;
        }
    }
}
