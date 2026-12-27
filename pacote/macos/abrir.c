// O que o Finder abre em Sonoteca.app: passa a vez ao script `sonoteca`, em Contents/Resources.
#include <limits.h>
#include <mach-o/dyld.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(void) {
    char raw[PATH_MAX], path[PATH_MAX], script[PATH_MAX + 32];
    uint32_t size = sizeof raw;
    if (_NSGetExecutablePath(raw, &size) != 0 || !realpath(raw, path)) return 1;
    *strrchr(path, '/') = 0;
    snprintf(script, sizeof script, "%s/../Resources/sonoteca", path);
    // Sem terminal, os erros precisam virar janela.
    setenv("SONOTECA_JANELA", "1", 1);
    execl("/bin/sh", "sh", script, (char *)0);
    return 1;
}
