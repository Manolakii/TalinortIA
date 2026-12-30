"""Internet malo de mentira, para probar el modo online en una sola compu.
  python tools/net_bad_line.py ESCUCHA DESTINO [demora_ms] [variación_ms] [perdidos_%] [segundos]
Los que se unen usan el puerto ESCUCHA; lo que llega sale para 127.0.0.1:DESTINO con esa demora (de ida)."""
import heapq, random, select, socket, sys, time

listen, target = int(sys.argv[1]), int(sys.argv[2])
delay, jitter, loss, secs = [float(x) for x in (sys.argv[3:7] + ["60", "15", "2", "200"][len(sys.argv) - 3:])]
random.seed(1)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", listen))
backs, owners, queue, n = {}, {}, [], 0
end = time.time() + secs
while time.time() < end:
    wait = max(0.0, min(0.05, queue[0][0] - time.time())) if queue else 0.05
    for sock in select.select([front] + list(backs.values()), [], [], wait)[0]:
        try:
            data, who = sock.recvfrom(65535)
        except ConnectionResetError:
            continue
        if sock is front:
            if who not in backs:
                backs[who] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                backs[who].bind(("127.0.0.1", 0))
                owners[backs[who]] = who
            out = (backs[who], ("127.0.0.1", target))
        else:
            out = (front, owners[sock])
        if random.random() * 100 < loss:
            continue
        n += 1
        heapq.heappush(queue, (time.time() + (delay + random.uniform(0, jitter)) / 1000, n, data, out))
    while queue and queue[0][0] <= time.time():
        _, _, data, (sock, to) = heapq.heappop(queue)
        try:
            sock.sendto(data, to)
        except OSError:
            pass
