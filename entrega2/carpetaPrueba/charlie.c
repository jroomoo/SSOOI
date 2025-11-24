/*.
 * PRÁCTICA 2: Los Ángeles de Charlie
 * Versión CON mmap() - Sin variables globales para PIDs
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
#include <sys/mman.h>

#define NUMBER_LIVES 20

/* Variables globales */
int usar_sleeps = 0;  // 0: modo rápido (sin sleeps), 1: modo normal (con sleeps)

void handlerAngelBorn(int sig) {return;}
void handlerMaloBorn(int sig) {return;} 
void handlerStartShooting(int sig) {return;}
void handlerMaloWins(int sig) { return; }
void handlerTerminate(int sig) { _exit(0); }

void handlerCtrlC(int sig) {
    // No podemos acceder a variables locales de mainCharlie desde aquí
    // Así que matamos a TODO el grupo de procesos y esperamos
    
    // Bloquear todas las señales durante la limpieza
    sigset_t mask, oldmask;
    sigfillset(&mask);
    sigprocmask(SIG_SETMASK, &mask, &oldmask);
    
    // Enviar SIGTERM a todo el grupo de procesos (todos los hijos)
    kill(0, SIGTERM);
    
    // Esperar a que todos los hijos terminen
    while (wait(NULL) > 0);
    
    // Mostrar mensaje y terminar
    write(1, "\nPrograma interrumpido\n", 23);
    
    _exit(0);  // Usar _exit para evitar que shell muestre "Terminado"
}

void waitTime(int segundos) {
    if (usar_sleeps) sleep(segundos);
}

void wait_signal(int signal) {
    sigset_t mask, oldmask;
    sigemptyset(&mask);
    sigaddset(&mask, signal);
    sigprocmask(SIG_BLOCK, &mask, &oldmask);
    sigsuspend(&oldmask);
    sigprocmask(SIG_SETMASK, &oldmask, NULL);
}

void mainCharlie(int argc, char *argv[]){
    char buffer[256];
    
    signal(SIGUSR1, handlerAngelBorn);
    signal(SIGINT, handlerCtrlC);

    sprintf(buffer, "CHARLIE: Soy el proceso principal, mi PID es %d\n", getpid());
    write(1, buffer, strlen(buffer));

    // Crear fichero pids.bin con 20 enteros a cero
    int fd = open("pids.bin", O_RDWR | O_CREAT | O_TRUNC, 0666);
    if (fd < 0) {
        perror("Error creando pids.bin");
        exit(1);
    }
    int zeros[NUMBER_LIVES] = {0};
    write(fd, zeros, sizeof(zeros));
    close(fd);
    
    pid_t pid_bosley = fork();
    if (pid_bosley == 0) {
        sprintf(buffer, "CHARLIE: Bosley, hijo de mis entretelas, tu PID es %d. Espero a que me avises...\n", getpid());
        write(1, buffer, strlen(buffer));
        char modo_str[20];
        sprintf(modo_str, "%d", usar_sleeps);
        execl(argv[0], argv[0], "bosley", modo_str, NULL);
        perror("execl bosley");
        exit(1);
    }
    
    wait_signal(SIGUSR1); // Esperar a que Bosley avise que los Ángeles han nacido
    sprintf(buffer, "CHARLIE: Veo que los Angeles ya han nacido. Creo al malo...\n");
    write(1, buffer, strlen(buffer));

    pid_t pid_malo = fork();
    if (pid_malo == 0) {
        sprintf(buffer, "CHARLIE: El malo ha nacido y su PID es %d. Aviso a Bosley\n", getpid());
        write(1, buffer, strlen(buffer));
        char modo_str[20];
        sprintf(modo_str, "%d", usar_sleeps);
        execl(argv[0], argv[0], "malo", modo_str, NULL);
        perror("execl malo");
        exit(1);
    }
    
    kill(pid_bosley, SIGUSR2); // Avisar a Bosley que el malo ha nacido
    int all_lives_used = 0;
    fd = open("pids.bin", O_RDWR);
    if (fd < 0) { perror("Error abriendo pids.bin"); exit(1); }
    int *pids_array = mmap(NULL, NUMBER_LIVES * sizeof(int),
                           PROT_READ, MAP_SHARED, fd, 0);
    if (pids_array == MAP_FAILED) { perror("Error mmap"); close(fd); exit(1); }
    close(fd);
    
    while(1){
        all_lives_used = 1;
        for (int i = 0; i < NUMBER_LIVES; i++) {
            if (pids_array[i] == 0) { all_lives_used = 0; break; }
        }

        if (all_lives_used) {
            sprintf(buffer, "CHARLIE: El malo ha sobrevivido a las 20 vidas! Matando a los ángeles...\n");
            write(1, buffer, strlen(buffer));
            kill(pid_malo, SIGUSR1);
            munmap(pids_array, NUMBER_LIVES * sizeof(int));
            exit(0);
        }
        
        int status;
        pid_t ended_pid = waitpid(-1, &status, WNOHANG);
        
        if(ended_pid == pid_bosley) {
            if (WIFEXITED(status)) {
                int target_pid;
                for (int i = 0; i < NUMBER_LIVES; i++) {
                    target_pid = pids_array[i];
                    if (target_pid > 0) {
                        if (kill(target_pid, 0) == 0) {
                            kill(target_pid, SIGTERM);
                        }
                    }
                }
                
                if(WEXITSTATUS(status) == 0) {
                    sprintf(buffer, "Charlie: Bien hecho, Sabrina, siempre fuiste mi favorita\n");
                    write(1, buffer, strlen(buffer));
                    sprintf(buffer, "Charlie: Kelly, mala suerte, tus compaNeras acertaron y tU, no\n");
                    write(1, buffer, strlen(buffer));
                    sprintf(buffer, "Charlie: Jill, no te preocupes, las pistolas no suelen funcionar cuando mAs lo necesitas\n");
                    write(1, buffer, strlen(buffer));
                }
                else if(WEXITSTATUS(status) == 1) {
                    sprintf(buffer, "Charlie: Jill, donde pones el ojo, pones la bala\n");
                    write(1, buffer, strlen(buffer));
                    sprintf(buffer, "Charlie: Kelly, mala suerte, tus compaNeras acertaron y tU, no\n");
                    write(1, buffer, strlen(buffer));
                    sprintf(buffer, "Charlie: Sabrina, otra vez serA, te apuntarE a una academia de tiro\n");
                    write(1, buffer, strlen(buffer));
                }
                else if(WEXITSTATUS(status) == 2) {
                    sprintf(buffer, "CHARLIE:Bravo por Kelly\n");
                    write(1, buffer, strlen(buffer));
                    sprintf(buffer, "Charlie: Sabrina, otra vez serA, te apuntarE a una academia de tiro\n");
                    write(1, buffer, strlen(buffer));
                    sprintf(buffer, "Charlie: Jill, no te preocupes, las pistolas no suelen funcionar cuando mAs lo necesitas\n");
                    write(1, buffer, strlen(buffer));
                }
                else if(WEXITSTATUS(status) != 4) {
                    sprintf(buffer, "Charlie: Pobre malo. Le habEis dejado como un colador... Sois unos Angeles letales\n");
                    write(1, buffer, strlen(buffer));
                }
                else{
                    sprintf(buffer, "Charlie: Increible! El malo ha sobrevivido sin que ningun angel le diera! Que desastre de angeles tengo...\n");
                    write(1, buffer, strlen(buffer));
                }
                
                munmap(pids_array, NUMBER_LIVES * sizeof(int));
                exit(0);
            }
        }
    }
}

void mainMalo(int argc, char *argv[]) {
    char buffer[256];
    int lives = 1;
    pid_t pidSon;
    usar_sleeps = atoi(argv[1]);

    signal(SIGTERM, handlerTerminate);

    int fd = open("pids.bin", O_RDWR);
    if (fd < 0) {
        perror("Error abriendo pids.bin");
        exit(1);
    }

    int *pids_array = mmap(NULL, NUMBER_LIVES * sizeof(int),
                           PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (pids_array == MAP_FAILED) {
        perror("Error en mmap");
        close(fd);
        exit(1);
    }
    close(fd);
    
    sigset_t pending;
    sigemptyset(&pending);
    
    while (lives < NUMBER_LIVES) {
        sigpending(&pending);
        if (sigismember(&pending, SIGUSR1)) {
            write(1, "MALO: Charlie me ha dicho que termine!\n", 40);
            munmap(pids_array, NUMBER_LIVES * sizeof(int));
            exit(0);
        }
        
        sprintf(buffer, "MALO: JA, JA, JA, me acabo de reencarnar y mi nuevo PID es: %d. QuE malo que soy...\n", getpid());
        write(1, buffer, strlen(buffer));

        pidSon = fork();

        if (pidSon == 0) {
            srand(time(NULL) + getpid());

            int pos, tries = 0;
            do {
                pos = rand() % NUMBER_LIVES;
                tries++;
                if (tries > 100) {
                    sprintf(buffer, "MALO: No encuentro hueco tras 100 intentos (PID %d)\n", getpid());
                    write(1, buffer, strlen(buffer));
                    munmap(pids_array, NUMBER_LIVES * sizeof(int));
                    _exit(1);
                }
            } while (pids_array[pos] != 0);

            pids_array[pos] = getpid();

            sprintf(buffer, "MALO: Me reencarno por %dª vez. Nuevo PID = %d (pos %d)\n",
                    lives + 1, getpid(), pos);
            write(1, buffer, strlen(buffer));

            lives++;
        }
        else if (pidSon > 0) {
            munmap(pids_array, NUMBER_LIVES * sizeof(int));
            _exit(0);
        }
        else {
            perror("fork");
            munmap(pids_array, NUMBER_LIVES * sizeof(int));
            _exit(1);
        }

        int tiempo_vida = 1 + (rand() % 3);
        waitTime(tiempo_vida);
    }

    sprintf(buffer, "MALO: He sobrevivido a mi vigEsima reencarnaciOn. Hago mutis por el foro\n");
    write(1, buffer, strlen(buffer));

    munmap(pids_array, NUMBER_LIVES * sizeof(int));
    _exit(0);
}

void mainBosley(int argc, char *argv[]){
    char buffer[256];
    int status;
    usar_sleeps = atoi(argv[1]);
    
    signal(SIGUSR2, handlerMaloBorn);
    signal(SIGTERM, handlerTerminate);
    
    sprintf(buffer, "BOSLEY: Hola, papA, dOnde estA mamA? Mi PID es %d y voy a crear a los Angeles...\n", getpid());
    write(1, buffer, strlen(buffer));
    
    pid_t pids_angels[3];
    char *names[] = {"sabrina", "jill", "kelly"};
    int i;
    sigset_t set;
    sigemptyset(&set);
    sigaddset(&set, SIGUSR1);
    sigprocmask(SIG_BLOCK, &set, NULL);

    for (i = 0; i < 3; i++) {
        pids_angels[i] = fork();
        if (pids_angels[i] == 0) {
            sprintf(buffer, "%s: Hola, he nacido y mi PID es %d\n", names[i], getpid());
            write(1, buffer, strlen(buffer));
            char modo_str[20];
            
            sprintf(modo_str, "%d", usar_sleeps);
            execl("charlie", names[i], names[i], modo_str, NULL);
            perror("execl angel");
            exit(1);
        }
    }
    
    kill(getppid(), SIGUSR1);
    wait_signal(SIGUSR2);
    sprintf(buffer, "BOSLEY: El malo estA creado. Aviso a los Angeles para que disparen\n");
    write(1, buffer, strlen(buffer));
    
    for(i = 0; i < 3; i++){
        kill(pids_angels[i], SIGUSR1);
    }
    
    int angel_finished = 0;
    pid_t pid_ended;
    int winner_index = 4;
    signal(SIGUSR1, handlerMaloWins);
    
    while(1){
        int status;
        pid_ended = waitpid(-1, &status, 0);
        
        if (WIFEXITED(status) && WEXITSTATUS(status) == 1) {
            for (int i = 0; i < 3; i++) {
                if (pids_angels[i] != pid_ended) {
                    winner_index = i;
                    kill(pids_angels[i], SIGTERM);
                }
            }
            sprintf(buffer, "BOSLEY: Los tres Angeles han acabado su misiOn. Informo del resultado a Charlie y muero\n");
            write(1, buffer, strlen(buffer));
            exit(winner_index);
        }
        
        if(angel_finished == 3) {
            sprintf(buffer, "BOSLEY: Los tres Angeles han acabado su misiOn. Informo del resultado a Charlie y muero\n");
            write(1, buffer, strlen(buffer));
            exit(winner_index);
        } 
        angel_finished++; 
    } 
}

void mainAngel(char *nombre, int argc, char *argv[]) {
    char buffer[256];
    usar_sleeps = atoi(argv[1]); 
    
    signal(SIGTERM, handlerTerminate);
    
    srand(time(NULL) + getpid());

    sprintf(buffer, "%s: Esperando señal para empezar a disparar...\n", nombre);
    write(1, buffer, strlen(buffer));

    sigsuspend(NULL);

    sprintf(buffer, "%s: Recibí la señal y empiezo a disparar!\n", nombre);
    write(1, buffer, strlen(buffer));

    int shots_remaining = 3;
    

    while (shots_remaining > 0) {
        int time_to_wait = 6 + (int)(rand() / (1.0 + RAND_MAX) * (12 - 6 + 1));
        waitTime(time_to_wait);
        int fd = open("pids.bin", O_RDONLY);
        if (fd < 0) {
            perror("Error abriendo pids.bin");
            break;
        }
        
        int *pids_array = mmap(NULL, NUMBER_LIVES * sizeof(int), 
                               PROT_READ, MAP_SHARED, fd, 0);
        if (pids_array == MAP_FAILED) {
            perror("Error en mmap");
            close(fd);
            break;
        }
        close(fd);

        int pos = 0 + (int)(rand() / (1.0 + RAND_MAX) * (NUMBER_LIVES - 0));
        int target_pid = pids_array[pos];
        
        munmap(pids_array, NUMBER_LIVES * sizeof(int));

        if (target_pid == 0) {
            sprintf(buffer, "%s: Pardiez! La pistola se ha encasquillado\n", nombre);
            write(1, buffer, strlen(buffer));
        } else {
            sprintf(buffer, "%s: Voy a disparar al PID %d\n", nombre, target_pid);
            write(1, buffer, strlen(buffer));

            int resultado = kill(target_pid, SIGTERM);
            if (resultado == 0) {
                sprintf(buffer, "%s: BINGO! He hecho diana! Un malo menos\n", nombre);
                write(1, buffer, strlen(buffer));
                exit(1);
            } else {
                sprintf(buffer, "%s: He fallado. Vuelvo a intentarlo\n", nombre);
                write(1, buffer, strlen(buffer));
            }
        }

        shots_remaining--;
    }
    
    sprintf(buffer, "%s: He fallado ya tres veces y no me quedan mAs balas. Muero\n", nombre);
    write(1, buffer, strlen(buffer));
    exit(0);
}

int main(int argc, char *argv[]) {
    usar_sleeps = 1;

    int rol_index = -1;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "veloz") == 0) {
            usar_sleeps = 0;
        } else if (strcmp(argv[i], "normal") == 0) {
            usar_sleeps = 1;
        } else if (strcmp(argv[i], "bosley") == 0 ||
                   strcmp(argv[i], "malo") == 0 ||
                   strcmp(argv[i], "sabrina") == 0 ||
                   strcmp(argv[i], "jill") == 0 ||
                   strcmp(argv[i], "kelly") == 0) {
            rol_index = i;
        }
    }

    if (rol_index != -1) {
        if (strcmp(argv[rol_index], "bosley") == 0)
            mainBosley(argc - rol_index, argv + rol_index);
        else if (strcmp(argv[rol_index], "malo") == 0)
            mainMalo(argc - rol_index, argv + rol_index);
        else if (strcmp(argv[rol_index], "sabrina") == 0 ||
                 strcmp(argv[rol_index], "jill") == 0 ||
                 strcmp(argv[rol_index], "kelly") == 0)
            mainAngel(argv[rol_index], argc - rol_index, argv + rol_index);
    } else {
        mainCharlie(argc, argv);
    }

    return 0;
}