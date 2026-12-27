// O macOS não tem setsid. Este só tira o PROGRAMA do grupo do terminal, com o mesmo pid:
//   setsid PROGRAMA...
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc < 2 || setsid() < 0) return 1;
    execvp(argv[1], argv + 1);
    return 127;
}
