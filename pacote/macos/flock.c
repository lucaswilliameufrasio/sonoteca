// O macOS não tem o comando flock. Este faz só o que o `sonoteca` usa:
//   flock [-n] DESCRITOR      flock ARQUIVO PROGRAMA...
#include <errno.h>
#include <fcntl.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>

int main(int argc, char **argv) {
    int i = 1, how = LOCK_EX;
    if (i < argc && strcmp(argv[i], "-n") == 0) { how |= LOCK_NB; i++; }
    if (i >= argc) return 64;
    char *end;
    int fd = (int)strtol(argv[i], &end, 10);
    if (*end) fd = open(argv[i], O_RDWR | O_CREAT, 0600);
    int r;
    while ((r = flock(fd, how)) != 0 && errno == EINTR) {}
    if (r != 0) return 1;
    if (++i >= argc) return 0;
    execvp(argv[i], argv + i);
    return 127;
}
