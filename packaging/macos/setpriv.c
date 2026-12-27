// O macOS não tem setpriv nem PR_SET_PDEATHSIG. Este faz só o que a Sonoteca usa:
//   setpriv --pdeathsig SINAL PROGRAMA...
// O processo vira o PROGRAMA, com o mesmo pid. Um filho fica de vigia e manda o SINAL a ele quando
// quem o abriu termina, mesmo morto à força.
#include <errno.h>
#include <signal.h>
#include <string.h>
#include <sys/event.h>
#include <unistd.h>

static void watch(pid_t parent, pid_t program, int sig) {
    // Outro grupo, para Ctrl+C não levar o vigia. Sem descritores: um pipe aberto aqui prenderia quem lê.
    setsid();
    int top = getdtablesize();
    for (int fd = 0; fd < top && fd < 65536; fd++) close(fd);
    int kq = kqueue();
    pid_t who[2] = { program, parent };
    for (int i = 0; i < 2; i++) {
        struct kevent k;
        EV_SET(&k, who[i], EVFILT_PROC, EV_ADD, NOTE_EXIT, 0, 0);
        if (kevent(kq, &k, 1, 0, 0, 0) == 0) continue;
        // Já terminou antes de o vigia começar.
        if (who[i] == parent) kill(program, sig);
        return;
    }
    struct kevent k;
    while (kevent(kq, 0, 0, &k, 1, 0) < 0 && errno == EINTR) {}
    if ((pid_t)k.ident == parent) kill(program, sig);
}

int main(int argc, char **argv) {
    if (argc < 4 || strcmp(argv[1], "--pdeathsig") != 0) return 64;
    int sig = strcmp(argv[2], "INT") == 0 ? SIGINT : SIGTERM;
    pid_t parent = getppid(), program = getpid();
    pid_t child = fork();
    if (child < 0) return 1;
    if (child == 0) { watch(parent, program, sig); _exit(0); }
    execvp(argv[3], argv + 3);
    return 127;
}
