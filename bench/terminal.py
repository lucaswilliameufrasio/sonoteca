# Abre `sonoteca servidor` num pseudoterminal, espera ligar, desliga do jeito pedido e mostra o que saiu
# depois disso e o código. Uso: terminal.py SONOTECA JEITO [COMANDO ANTES DE DESLIGAR]
import os, pty, select, signal, subprocess, sys, time

app, how = sys.argv[1:3]
pid, fd = pty.fork()
if pid == 0:
    if how == "ignorado":
        signal.signal(signal.SIGINT, signal.SIG_IGN)
    os.execv(app, [app, "servidor"])


def read(limit, until=None):
    text, end = b"", time.time() + limit
    while time.time() < end and not (until and until in text):
        if not select.select([fd], [], [], 0.1)[0]:
            continue
        try:
            part = os.read(fd, 4096)
        except OSError:
            break
        if not part:
            break
        text += part
    return text.decode(errors="replace")


def child(name):
    return int(subprocess.run(["pgrep", "-P", str(pid), "-x", name], capture_output=True, text=True, check=True).stdout)


start = read(60, b"Ctrl+C desliga.")
if "Ctrl+C desliga." not in start:
    sys.exit(f"não ligou: {start}")
read(1.2)
if len(sys.argv) > 3:
    subprocess.run(["bash", "-c", sys.argv[3]], check=True)
if how in ("ctrl-c", "ignorado"):
    os.write(fd, b"\x03")
elif how == "ctrl-c-duas":
    os.write(fd, b"\x03")
    time.sleep(0.3)
    os.write(fd, b"\x03")
elif how.startswith("grupo-"):
    os.killpg(pid, signal.Signals["SIG" + how[6:].upper()])
elif how in ("term", "hup"):
    os.kill(pid, signal.Signals["SIG" + how.upper()])
elif how == "fechar":
    os.close(fd)
else:
    os.kill(child(how), signal.SIGKILL)
left = "" if how == "fechar" else read(20)
code = os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])
print(" ".join([*left.replace("^C", "").split(), f"código {code}"]))
