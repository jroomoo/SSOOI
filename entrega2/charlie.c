    /*
    * PRÁCTICA 2: Los Ángeles de Charlie
    * Versión SIN mmap() → usa fichero normal con lseek/read/write
    */

    #include <stdio.h>
    #include <stdlib.h>
    #include <string.h>
    #include <unistd.h>
    #include <sys/types.h>
    #include <sys/wait.h>
    #include <signal.h>
    #include <time.h>
    #include <fcntl.h>
    // <sys/mman.h> ELIMINADO

    #define NUM_REENCARNACIONES 20
    #define TAM_FICHERO (NUM_REENCARNACIONES * sizeof(int))
    #define PIDS_FILE "pids.bin"

    /* Variables globales */
    int usar_sleeps = 1;
    pid_t pid_bosley = 0;
    pid_t pid_charlie = 0;
    pid_t pid_sabrina = 0;
    pid_t pid_jill = 0;
    pid_t pid_kelly = 0;

    volatile sig_atomic_t angeles_creados = 0;
    volatile sig_atomic_t malo_creado = 0;
    volatile sig_atomic_t empezar_disparar = 0;

    /*
    * ============================================
    * FUNCIONES AUXILIARES
    * ============================================
    */

    void dormir(int segundos) {
        if (usar_sleeps) sleep(segundos);
    }

    int aleatorio(int a, int b) {
        return a + (int)(rand() / (1.0 + RAND_MAX) * (b - a + 1));
    }

    /* -------------------------------------------------
    Funciones para acceder al fichero pids.bin sin mmap
    ------------------------------------------------- */
        static int fd_pids = -1;   // descriptor global (solo para el malo y ángeles)

    void abrir_pids(void) {
        fd_pids = open(PIDS_FILE, O_RDWR);
        if (fd_pids < 0) {
            perror("open pids.bin");
            exit(1);
        }
    }

    void cerrar_pids(void) {
        if (fd_pids >= 0) {
            close(fd_pids);
            fd_pids = -1;
        }
    }

    /* Leer el PID almacenado en la posición "pos" (0..19) */
    pid_t leer_pid(int pos) {
        pid_t pid;
        if (lseek(fd_pids, pos * sizeof(int), SEEK_SET) < 0 ||
            read(fd_pids, &pid, sizeof(int)) != sizeof(int)) {
            return 0;
        }
        return pid;
    }

    /* Escribir un PID en la posición "pos" */
    void escribir_pid(int pos, pid_t pid) {
        if (lseek(fd_pids, pos * sizeof(int), SEEK_SET) < 0 || write(fd_pids, &pid, sizeof(int)) != sizeof(int)) {
                perror("write pids.bin");
                exit(1);
        }
    }

    /* Poner a cero una posición (útil para depuración) */
    void limpiar_posicion(int pos) {
        pid_t cero = 0;
        escribir_pid(pos, cero);
    }

    /*
    * ============================================
    * MANEJADORES DE SEÑALES
    * ============================================
    */
    void manejador_angeles_creados(int sig)   { angeles_creados = 1; }
    void manejador_malo_creado(int sig)       { malo_creado = 1; }
    void manejador_empezar_disparar(int sig) {
        char buffer[256];
        sprintf(buffer, "ANGEL: Recibí señal para empezar a disparar!\n");
        write(1, buffer, strlen(buffer));
        empezar_disparar = 1;
    }

    /*
    * ============================================
    * FUNCIÓN MAIN_ANGEL (Sabrina / Jill / Kelly)
    * ============================================
    */
    void main_angel(char *nombre, int argc, char *argv[]) {
        char buffer[256];
        int disparos_restantes = 3;

        srand(time(NULL) + getpid());

        sprintf(buffer, "%s: Hola, he nacido y mi PID es %d\n", nombre, getpid());
        write(1, buffer, strlen(buffer));

        signal(SIGUSR1, manejador_empezar_disparar);

        sprintf(buffer, "%s: Esperando orden de Bosley para disparar...\n", nombre);
        write(1, buffer, strlen(buffer));

        while (!empezar_disparar) pause();

        abrir_pids();

        while (disparos_restantes > 0) {
            int tiempo_espera = aleatorio(6, 12);
            dormir(tiempo_espera);

            int posicion = aleatorio(0, NUM_REENCARNACIONES - 1);
            pid_t pid_objetivo = leer_pid(posicion);

            if (pid_objetivo == 0) {
                sprintf(buffer, "%s: Pardiez! La pistola se ha encasquillado\n", nombre);
                write(1, buffer, strlen(buffer));
            } else {
                sprintf(buffer, "%s: Voy a disparar al PID %d\n", nombre, pid_objetivo);
                write(1, buffer, strlen(buffer));

                if (kill(pid_objetivo, SIGTERM) == 0) {
                    dormir(1);

                        {   // ya no existe
                        sprintf(buffer, "%s: BINGO! He hecho diana! Un malo menos\n", nombre);
                        write(1, buffer, strlen(buffer));
                        cerrar_pids();
                        exit(0);
                    } else {
                        sprintf(buffer, "%s: He fallado. Vuelvo a intentarlo\n", nombre);
                        write(1, buffer, strlen(buffer));
                    }
                } else {
                    sprintf(buffer, "%s: He fallado. Vuelvo a intentarlo\n", nombre);
                    write(1, buffer, strlen(buffer));
                }
            }
            disparos_restantes--;
        }

        sprintf(buffer, "%s: He fallado ya tres veces y no me quedan más balas. Muero\n", nombre);
        write(1, buffer, strlen(buffer));
        cerrar_pids();
        exit(1);
    }

    /* wrappers */
    void main_sabrina(int argc, char *argv[]) { main_angel("SABRINA", argc, argv); }
    void main_jill   (int argc, char *argv[]) { main_angel("JILL",    argc, argv); }
    void main_kelly  (int argc, char *argv[]) { main_angel("KELLY",   argc, argv); }

    /*
    * ============================================
    * FUNCIÓN MAIN_MALO
    * ============================================
    */
    void main_malo(int argc, char *argv[]) {
        char buffer[256];
        int reencarnacion = 1;
        pid_t pid_hijo;

        srand(time(NULL) + getpid());
        abrir_pids();

        while (reencarnacion <= NUM_REENCARNACIONES) {
            sprintf(buffer,
                    "MALO: JA, JA, JA, me acabo de reencarnar y mi nuevo PID es: %d. Qué malo que soy...\n",
                    getpid());
            write(1, buffer, strlen(buffer));

            /* buscar hueco libre */
            int posicion;
            do {
                posicion = aleatorio(0, NUM_REENCARNACIONES - 1);
            } while (leer_pid(posicion) != 0);

            escribir_pid(posicion, getpid());

            int tiempo_vida = aleatorio(1, 3);
            dormir(tiempo_vida);

            if (reencarnacion == NUM_REENCARNACIONES) {
                sprintf(buffer, "MALO: He sobrevivido a mi vigésima reencarnación. Hago mutis por el foro\n");
                write(1, buffer, strlen(buffer));
                cerrar_pids();
                exit(0);
            }

            pid_hijo = fork();
            if (pid_hijo < 0) {
                perror("fork malo");
                cerrar_pids();
                exit(1);
            }

            if (pid_hijo == 0) {               // hijo → nueva reencarnación
                reencarnacion++;
                srand(time(NULL) + getpid());
                continue;
            } else {                           // padre → muere
                cerrar_pids();
                exit(0);
            }
        }
    }

    /*
    * ============================================
    * MAIN_BOSLEY, MAIN_CHARLIE y main() (sin cambios relevantes)
    * ============================================
    */
    void main_bosley(int argc, char *argv[]) {
        /* ... exactamente igual que el original ... */
        /* (solo copio la parte que cambió mínimamente: no toca pids.bin) */
        char buffer[256];
        pid_t pids_angeles[3];
        int codigos_retorno[3];
        int i;

        sprintf(buffer, "BOSLEY: Hola, papá, dónde está mamá? Mi PID es %d y voy a crear a los Angeles...\n", getpid());
        write(1, buffer, strlen(buffer));

        signal(SIGUSR1, manejador_malo_creado);

        char *nombres[] = {"sabrina", "jill", "kelly"};

        for (i = 0; i < 3; i++) {
            pids_angeles[i] = fork();
            if (pids_angeles[i] == 0) {
                char modo_str[20];
                sprintf(modo_str, "%d", usar_sleeps);
                execl("./charlie", nombres[i], modo_str, NULL);
                perror("execl angel");
                exit(1);
            }
        }

        dormir(1);
        sprintf(buffer, "BOSLEY: Los tres Angeles han nacido. Aviso a Charlie\n");
        write(1, buffer, strlen(buffer));
        kill(pid_charlie, SIGUSR2);

        sprintf(buffer, "BOSLEY: Esperando a que Charlie cree al malo...\n");
        write(1, buffer, strlen(buffer));
        while (!malo_creado) pause();

        sprintf(buffer, "BOSLEY: El malo está creado. Aviso a los Angeles para que disparen\n");
        write(1, buffer, strlen(buffer));

        for (i = 0; i < 3; i++) kill(pids_angeles[i], SIGUSR1);

        for (i = 0; i < 3; i++) {
            int status;
            waitpid(pids_angeles[i], &status, 0);
            if (WIFEXITED(status))
                codigos_retorno[i] = WEXITSTATUS(status);
        }

        int resultado = (codigos_retorno[0] == 0 || codigos_retorno[1] == 0 || codigos_retorno[2] == 0) ? 0 : 1;
        exit(resultado);
    }

    void main_charlie(int argc, char *argv[]) {
        char buffer[256];
        pid_t pid_malo;
        int status_bosley, status_malo;
        int fd;
        int ceros[NUM_REENCARNACIONES] = {0};

        pid_charlie = getpid();

        sprintf(buffer, "CHARLIE: Soy el proceso principal, mi PID es %d\n", getpid());
        write(1, buffer, strlen(buffer));

        signal(SIGUSR2, manejador_angeles_creados);

        /* crear fichero pids.bin con 20 ceros */
        fd = open(PIDS_FILE, O_CREAT | O_TRUNC | O_RDWR, 0666);
        if (fd < 0) { perror("create pids.bin"); exit(1); }
        write(fd, ceros, TAM_FICHERO);
        close(fd);

        sprintf(buffer, "CHARLIE: Fichero pids.bin creado correctamente\n");
        write(1, buffer, strlen(buffer));

        /* crear Bosley */
        pid_bosley = fork();
        if (pid_bosley == 0) {
            char pid_str[20], modo_str[20];
            sprintf(pid_str, "%d", getppid());
            sprintf(modo_str, "%d", usar_sleeps);
            execl("./charlie", "bosley", pid_str, modo_str, NULL);
            perror("execl bosley");
            exit(1);
        }

        while (!angeles_creados) pause();

        /* crear malo */
        pid_malo = fork();
        if (pid_malo == 0) {
            char modo_str[20];
            sprintf(modo_str, "%d", usar_sleeps);
            execl("./charlie", "malo", modo_str, NULL);
            perror("execl malo");
            exit(1);
        }

        sprintf(buffer, "CHARLIE: El malo ha nacido y su PID es %d. Aviso a Bosley\n", pid_malo);
        write(1, buffer, strlen(buffer));
        kill(pid_bosley, SIGUSR1);

        waitpid(pid_malo, &status_malo, 0);
        waitpid(pid_bosley, &status_bosley, 0);

        if (WIFEXITED(status_bosley) && WEXITSTATUS(status_bosley) == 0)
            sprintf(buffer, "CHARLIE: Bien hecho! Un ángel logró acabar con el malo\n");
        else
            sprintf(buffer, "CHARLIE: El pájaro voló. Ahora se pone tibio a daiquiris en el Caribe\n");
        write(1, buffer, strlen(buffer));

        unlink(PIDS_FILE);
    }

    int main(int argc, char *argv[]) {
        /* identificación del rol (igual que antes) */
        if (strstr(argv[0], "bosley") != NULL) {
            if (argc >= 3) { pid_charlie = atoi(argv[1]); usar_sleeps = atoi(argv[2]); }
            main_bosley(argc, argv);
        }
        else if (strstr(argv[0], "malo") != NULL) {
            if (argc >= 2) usar_sleeps = atoi(argv[1]);
            main_malo(argc, argv);
        }
        else if (strstr(argv[0], "sabrina") != NULL) { if (argc >= 2) usar_sleeps = atoi(argv[1]); main_sabrina(argc, argv); }
        else if (strstr(argv[0], "jill")    != NULL) { if (argc >= 2) usar_sleeps = atoi(argv[1]); main_jill   (argc, argv); }
        else if (strstr(argv[0], "kelly")   != NULL) { if (argc >= 2) usar_sleeps = atoi(argv[1]); main_kelly  (argc, argv); }
        else {
            /* Charlie */
            if (argc > 2) { fprintf(stderr, "Uso: %s [normal|veloz]\n", argv[0]); exit(1); }
            if (argc == 2) usar_sleeps = (strcmp(argv[1], "veloz") == 0) ? 0 : 1;
            main_charlie(argc, argv);
        }
        return 0;
    }