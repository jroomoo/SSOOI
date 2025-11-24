        #!/bin/bash
            RED='\033[0;31m'
            GREEN='\033[0;32m'
            AMARILLO='\033[0;33m'
            AZUL='\033[0;34m'
            MAGENTA='\033[0;35m'
            CYAN='\033[0;36m'
            BLANCO='\033[1;37m'
            RESET='\033[0m'
            clear
            

            CONFIG_FILE="config.cfg"

            
            JUGADORES=0          
            PV=0                 
            ESTRATEGIA=0         
            MAXIMO=0             
            LOG=""               

           
            declare -a CARTA_NOMBRE   
            declare -a CARTA_TIPO     
            declare -a CARTA_VALOR    

            
            declare -A JUGADORES_CARTAS        
            declare -a CANTIDAD_CARTAS         
            declare -a JUGADOR_PV              
            declare -a JUGADOR_VIVO            
            declare -a JUGADOR_ESCUDO         
            declare -a JUGADOR_CONTRAATAQUE   
            declare -a ACABADO_CARTAS          
        
            JUGADORES_VIVOS=0                  
            CANTIDAD_JUGADORES_SIN_CARTAS=0    
            CARTAS_JUGADAS=0      
            IDX_GANADOR=0                  
            

            if ! test -f "config.cfg"
            then
            echo -e "${RED} No existe fichero de configuracion :( ${RESET}"
            exit 1
            fi


            tab() {
                echo -e "\t"
            }
            mostrar_config() {
                echo -e "${CYAN}=== CONFIGURACIÓN ACTUAL ===${RESET}"
                cat "$CONFIG_FILE"
                echo ""
            }
            mostrar_jugador() {
                local jugador_num=$1
                local fila=$2
                local columna=$3
                echo -e "\033[${fila};${columna}H${AMARILLO}--- Jugador $jugador_num ---${RESET}"
                echo -e "\033[$((fila+1));${columna}HPV: ${JUGADOR_PV[$jugador_num]}"
                echo -e "\033[$((fila+2));${columna}HVivo: ${JUGADOR_VIVO[$jugador_num]}"
                echo -e "\033[$((fila+3));${columna}HEscudo: ${JUGADOR_ESCUDO[$jugador_num]}"
                echo -e "\033[$((fila+4));${columna}HContraataque: ${JUGADOR_CONTRAATAQUE[$jugador_num]}"
            }
            mostrar_mapa() {
                local num_jugadores=$1
                clear
                echo -e "${CYAN}=== ESTADO INICIAL DE LOS JUGADORES ===${RESET}"
                if [ "$num_jugadores" -ge 1 ]; then
                    mostrar_jugador 1 3 2
                fi
                if [ "$num_jugadores" -ge 2 ]; then
                    mostrar_jugador 2 3 55
                fi
                if [ "$num_jugadores" -ge 3 ]; then
                    mostrar_jugador 3 10 2
                fi
                if [ "$num_jugadores" -ge 4 ]; then
                    mostrar_jugador 4 10 55
                fi
                
                echo -e "\033[17;1H${BLANCO}Presiona Enter para comenzar los turnos...${RESET}"
                read -p ""
                clear
            }
            mostrar_cartas() {
                local jugador_num=$1
                echo -e "${AMARILLO}--- Cartas del Jugador $jugador_num ---${RESET}"
                read -ra temp_cartas <<< "${JUGADORES_CARTAS[$jugador_num]}"
                
                
                local num_cartas=${CANTIDAD_CARTAS[$jugador_num]}
                
                for ((i=0; i<$num_cartas; i++)); do
                    local carta_idx=${temp_cartas[$i]}
                    
                    echo -e "${BLANCO}$((i + 1)). ${CARTA_NOMBRE[$((carta_idx + 1))]} | Tipo: ${CARTA_TIPO[$((carta_idx + 1))]} | Valor: ${CARTA_VALOR[$((carta_idx + 1))]}${RESET}"
                done
            }
            escoger_carta_segun_valor() {
                local valor="$1"
                local jugador_num="$2"
                local valor2="$3"
                local -a temp_cartas=(${JUGADORES_CARTAS[$jugador_num]})
                local num_cartas=${CANTIDAD_CARTAS[$jugador_num]:-0}

                for ((i = 0; i < num_cartas; i++)); do
                    local carta_idx=${temp_cartas[i]}
                    local tipo_carta="${CARTA_TIPO[$((carta_idx + 1))]}"
                    local tipo_carta2="${CARTA_NOMBRE[$((carta_idx + 1))]}"
                    local nombre_carta="${CARTA_NOMBRE[$((carta_idx + 1))]}"

                    if [[ "$tipo_carta" == "$valor" ]] || [[ "$tipo_carta2" == "$valor2" ]]; then
                        echo $((i + 1))  
                        return
                    fi
                done

                
                echo $(( (RANDOM % num_cartas) + 1 ))
            }
            mostrar_puntos_suspensivos(){
                for ((dot=0; dot<3; dot++)); do
                    echo -ne "."
                    for ((i=0; i<2000; i++)); do
                        :
                    done
                done
                echo -ne "\r\033[K" 
            }
            eliminar_carta() {
                local jugador_num=$1
                local carta_idx=$2  
                
                
                read -ra temp_cartas <<< "${JUGADORES_CARTAS[$jugador_num]}"
                
                if [ $carta_idx -lt 0 ] || [ $carta_idx -ge ${#temp_cartas[@]} ]; then
                    echo -e "${RED}ERROR: Índice de carta inválido${RESET}"
                    return 1
                fi
                
                echo -e "${CYAN}Se ha usado la carta: $((carta_idx + 1)): ${CARTA_NOMBRE[$((temp_cartas[carta_idx] + 1))]}${RESET}"
                mostrar_puntos_suspensivos
                
                local nuevas_cartas=()
                for i in "${!temp_cartas[@]}"; do
                    if [ $i -ne $carta_idx ]; then
                        nuevas_cartas+=("${temp_cartas[$i]}")
                    fi
                done
                
                JUGADORES_CARTAS[$jugador_num]="${nuevas_cartas[*]}"
            }
            mostrar_indices_cartas() {
                local jugador_num=$1
                echo -e "${AMARILLO}--- Índices de las cartas del Jugador $jugador_num ---${RESET}"
                local temp_cartas=(${JUGADORES_CARTAS[$jugador_num]})
                for idx in "${temp_cartas[@]}"; do
                    echo "$idx"
                done
            }
            lanzar_dado() {
                
                caras=(
                         "                         ┌─────────┐
                        │         │
                        │    ●    │
                        │         │
                        └─────────┘" 

                        "                         ┌─────────┐
                        │ ●       │
                        │         │
                        │       ● │
                        └─────────┘" 

                        "                         ┌─────────┐
                        │ ●       │
                        │    ●    │
                        │       ● │
                        └─────────┘" 

                        "                         ┌─────────┐
                        │ ●     ● │
                        │         │
                        │ ●     ● │
                        └─────────┘" 

                        "                         ┌─────────┐
                        │ ●     ● │
                        │    ●    │
                        │ ●     ● │
                        └─────────┘" 

                        "                         ┌─────────┐
                        │ ●     ● │
                        │ ●     ● │
                        │ ●     ● │
                        └─────────┘" 
                    )

                
                local resultado=$1

                echo -ne " Lanzando el dado"
                echo -e "\n"

                echo -e "\r${caras[$((resultado-1))]}"
                echo "→ Número obtenido: $resultado"
                echo ""
                sleep 2
            }
            num_random() {
                local max=$1
                echo $(( (RANDOM % max) + 1 ))
            }
            crear_arrays_jugadores() {
                        local cartas_data=(
                                "Espada corta|ataque|2"
                                "Espada larga|ataque|4"
                                "Espada larga|ataque|4"
                                "Hacha|ataque|6"
                                "Escudo básico|defensa|4"
                                "Escudo básico|defensa|4"
                                "Escudo reforzado|defensa|6"
                                "Curación|magia|3"
                                "Robo de carta|magia|1"
                                "Contraataque|magia|0"
                        )
                        
                        for ((i=0; i<${#cartas_data[@]}; i++)); do
                            IFS='|' read nombre tipo valor <<< "${cartas_data[$i]}"
                            indice=$((i+1))
                            CARTA_NOMBRE[$indice]="$nombre"
                            CARTA_TIPO[$indice]="$tipo"
                            CARTA_VALOR[$indice]=$valor
                        done

                        for ((j=1; j<=$JUGADORES; j++)); do
                            echo -e "${CYAN} Barajando las cartas del jugador $j ${RESET}"
                            mostrar_puntos_suspensivos
                        done
                        indices=(0 1 2 3 4 5 6 7 8 9)  
                        for ((j=1; j<=$JUGADORES; j++)); do 

                            for ((i=${#indices[@]}-1; i>=0; i--)); do 
                                random_index=$(num_random "$((i + 1))")
                                temp=${indices[i]}
                                indices[i]=${indices[random_index]}
                                indices[random_index]=$temp
                            done
                            JUGADORES_CARTAS[$j]="${indices[*]}"   
                        done

                        JUGADORES_VIVOS=0
                        for((i=1; i<=$JUGADORES; i++)); do
                            JUGADOR_PV[$i]=$PV
                            JUGADOR_VIVO[$i]=1
                            JUGADOR_ESCUDO[$i]=0
                            JUGADOR_CONTRAATAQUE[$i]=0
                            (( JUGADORES_VIVOS++ ))
                            CANTIDAD_CARTAS[$i]=5
                            ACABADO_CARTAS[$i]=0
                        done

            }
            aplicar_dano() {
                local objetivo=$1
                local dano=$2
                local atacante=$3
                local dano_original=${4:-$dano}

                if [ "${JUGADOR_ESCUDO[$objetivo]}" -gt 0 ]; then
                    if [ "${JUGADOR_ESCUDO[$objetivo]}" -ge "$dano" ]; then
                        JUGADOR_ESCUDO[$objetivo]=$(( JUGADOR_ESCUDO[$objetivo] - dano ))
                        dano=0
                    else
                        dano=$(( dano - JUGADOR_ESCUDO[$objetivo] ))
                        JUGADOR_ESCUDO[$objetivo]=0
                    fi
                fi

                JUGADOR_PV[$objetivo]=$(( JUGADOR_PV[$objetivo] - dano ))

                if [ "${JUGADOR_CONTRAATAQUE[$objetivo]}" -eq 1 ] && [ -n "$atacante" ]; then
                    echo -e "${MAGENTA}¡Jugador $objetivo contraataca al $atacante!${RESET}"
                    local contra=$(( dano_original / 2 ))
                    
                    aplicar_dano "$atacante" "$contra" "" "$dano_original"
                    JUGADOR_CONTRAATAQUE[$objetivo]=0
                fi
            }
            mostrar_menu_config() {
                echo ""
                echo "¿Qué deseas modificar?"
                echo "1) JUGADORES"
                echo "2) PV"
                echo "3) ESTRATEGIA"
                echo "4) MAXIMO"
                echo "5) LOG"
                echo "0) Volver al menú principal"
            }
            validar_numero() {
                local mensaje="$1"
                local min="$2"
                local max="$3"
                local valor
                local flag=0

                while [ "$flag" -eq 0 ]; do
                    read -p "$mensaje " valor
                    if ! [[ "$valor" =~ ^[0-9]+$ ]]; then
                        echo -e "${RED}Error: Debes introducir un número    ${RESET}">&2
                    elif [ "$valor" -lt "$min" ] || [ "$valor" -gt "$max" ]; then
                        echo -e "${RED}Error: Debe estar entre $min y $max${RESET}">&2
                    else
                        echo "$valor"   
                        flag=1
                    fi
                done
            }
            validar_puntos_maximo() {
                local mensaje="$1"
                local valor

                while true; do
                    read -p "$mensaje (0=desactivado, 10-30): " valor

                    
                    if ! [[ "$valor" =~ ^[0-9]+$ ]]; then
                        echo -e "${RED}Error: Debes introducir un número${RESET}">&2
                        continue
                    fi

                    
                    if [ "$valor" -eq 0 ] || ([ "$valor" -ge 10 ] && [ "$valor" -le 30 ]); then
                        echo "$valor"
                        return 0
                    else
                        echo -e "${RED}Error: Debe ser 0 (desactivado) o entre 10 y 30${RESET}">&2
                    fi
                done
            }
            guardar_partida_log() {
                local ganador=$1
                local archivo_log="$LOG"
                
                
                local duracion=$SECONDS
                
                local fecha=$(date +%d/%m/%y)
                local hora=$(date +%H:%M:%S)
                
                
                local tcz=0  
                local tcm=0  
                local tcj=0  
                
                
                for ((i=1; i<=$JUGADORES; i++)); do
                    tcm=$((tcm + CANTIDAD_CARTAS[$i]))
                done
                
                tcj=$CARTAS_JUGADAS
                
            
                tcz=$(( (10 * JUGADORES) - tcm - tcj ))
                
                
                local p1="-"
                local p2="-"
                local p3="-"
                local p4="-"
                
                if [ $JUGADORES -ge 1 ]; then p1=${JUGADOR_PV[1]}; fi
                if [ $JUGADORES -ge 2 ]; then p2=${JUGADOR_PV[2]}; fi
                if [ $JUGADORES -ge 3 ]; then p3=${JUGADOR_PV[3]}; fi
                if [ $JUGADORES -ge 4 ]; then p4=${JUGADOR_PV[4]}; fi
                
                
                local linea_log="${fecha}|${hora}|${duracion}|${JUGADORES}|${PV}|${ESTRATEGIA}|${MAXIMO}|${ganador}|${p1}|${p2}|${p3}|${p4}|${tcz}|${tcm}|${tcj}"
                
                
                echo "$linea_log" >> "$archivo_log"
                
                echo -e "${GREEN}Partida guardada en el log${RESET}"
                echo -e "${CYAN}Duración: ${duracion}s | Ganador: Jugador $ganador${RESET}"
            }
            validar_log(){
                while true; do
                    read -p "Introduce la ruta del archivo de LOG: " ruta_log
                    
                    
                    ruta_log=$(echo "$ruta_log" | xargs)
                    
                    
                    [ -z "$ruta_log" ] && { echo -e "${RED}Error: Ruta vacía${RESET}"; continue; }>&2
                    
                    
                    [ ! -e "$ruta_log" ] && { echo -e "${RED}Error: El archivo no existe${RESET}"; continue; }>&2
                    
                    
                    [ ! -f "$ruta_log" ] && { echo -e "${RED}Error: No es un archivo regular${RESET}"; continue; }>&2
                    
                    
                    [ ! -r "$ruta_log" ] && { echo -e "${RED}Error: Sin permiso de lectura${RESET}"; continue; }>&2
                    
                    
                    [ ! -w "$ruta_log" ] && { echo -e "${RED}Error: Sin permiso de escritura${RESET}"; continue; }>&2
                    
                    
                    echo "$ruta_log"
                    return 0
                done
            }



            
            while true; do
                echo "C)CONFIGURACION"
                echo "J)JUGAR"
                echo "E)ESTADISTICAS"
                echo "S)SALIR"
                echo ""El Duelo". Introduzca una opción >>  "               
                read
                case $REPLY in
                    
                    c|C)
                        flag=0
                        while [ "$flag" -eq 0 ]; do
                            clear
                            mostrar_config
                            mostrar_menu_config
                            opcion_config=$(validar_numero "Opción >> " 0 5)

                            case "$opcion_config" in
                                1)
                                    nuevo_valor=$(validar_numero "Introduce el nuevo número de JUGADORES" 2 4)
                                    variable="JUGADORES"
                                    clear
                                    echo "JUGADORES = $nuevo_valor"
                                    ;;
                                2)
                                    nuevo_valor=$(validar_numero "Introduce el nuevo valor de PV" 10 30)
                                    variable="PV"
                                    clear
                                    echo "PV = $nuevo_valor"
                                    ;;
                                3)
                                    nuevo_valor=$(validar_numero "Introduce ESTRATEGIA" 0 2)
                                    variable="ESTRATEGIA"
                                    clear
                                    echo "ESTRATEGIA = $nuevo_valor"
                                    ;;
                                4)
                                    nuevo_valor=$(validar_puntos_maximo "Introduce MAXIMO" )
                                    variable="MAXIMO"
                                    clear
                                    echo "MAXIMO = $nuevo_valor"
                                    ;;
                                5)
                                    nuevo_valor=$(validar_log)
                                    variable="LOG"
                                    clear
                                    echo "LOG = $nuevo_valor"
                                    ;;
                                0)
                                    flag=1
                                    continue
                                    ;;
                            esac
                            
                            TEMP_FILE="${CONFIG_FILE}.tmp"
                            > "$TEMP_FILE"

                            while IFS= read -r linea; do
                                    
                                    nombre_var=$(echo "$linea" | cut -d'=' -f1)
                                    
                                    if [ "$nombre_var" = "$variable" ]; then
                                        echo "${variable}=${nuevo_valor}" >> "$TEMP_FILE"
                                    else
                                        echo "$linea" >> "$TEMP_FILE"
                                    fi
                                done < "$CONFIG_FILE"

                            cat "$TEMP_FILE" > "$CONFIG_FILE"
                            rm -f "$TEMP_FILE"

                            echo -e "${GREEN}¡Valor actualizado correctamente!${RESET}"
                            echo "Nuevo contenido:"
                            grep "^$variable=" "$CONFIG_FILE"
                            sleep 1
                        done
                        ;;

                    e|E)  
                        LOG=$(grep "^LOG=" "$CONFIG_FILE" | cut -d'=' -f2)
                        
                        if [ ! -f "$LOG" ]; then
                            echo -e "${RED}Error: El archivo de log no existe${RESET}"
                        elif [ ! -s "$LOG" ]; then
                            echo -e "${AMARILLO}No hay partidas registradas todavía${RESET}"
                        else
                            
                            
                            echo -e "${CYAN}Total de partidas jugadas:${RESET}"
                            total_partidas=$(awk -F'|' 'NR==1 {total=1}{total++} END {print total}' "$LOG")
                            echo "  $total_partidas"

                            
                            echo -e "${CYAN}Media del tiempo de todas las partidas:${RESET}"
                            suma=$(awk -F'|' '{sum += $3} END {print sum}' "$LOG")
                            media=$(( $suma / $total_partidas ))
                            echo "  $media"
                                
                            
                            
                            echo -e "${CYAN}Partida más corta:${RESET}"

                            linea_min=$(awk -F'|' 'NR==1 {min=$3; linea=$0} $3 < min {min=$3; linea=$0} END {print linea}' "$LOG")
                            echo "  $linea_min"
                        

                            
                            echo -e "${CYAN}Partida con más pv:${RESET}"
                            
                            linea_max_pv=$(awk -F'|' 'NR==1 {max=$5; linea=$0} $5 > max {max=$5; linea=$0} END {print linea}' "$LOG")
                            echo "  $linea_max_pv"
                            
                            
                            echo -e "${CYAN}Número de partidas ganadas por cada jugador:${RESET}"

                            
                            v1=$(awk -F'|' '$8 == "1" {count++} END {print count+0}' "$LOG")
                            v2=$(awk -F'|' '$8 == "2" {count++} END {print count+0}' "$LOG")
                            v3=$(awk -F'|' '$8 == "3" {count++} END {print count+0}' "$LOG")
                            v4=$(awk -F'|' '$8 == "4" {count++} END {print count+0}' "$LOG")

                            echo "  Jugador 1: $v1 victoria(s) - ("$(( 100 * $v1 / $total_partidas ))"%)"
                            echo "  Jugador 2: $v2 victoria(s) - ("$(( 100 * $v2 / $total_partidas ))"%)"
                            echo "  Jugador 3: $v3 victoria(s) - ("$(( 100 * $v3 / $total_partidas ))"%)"
                            echo "  Jugador 4: $v4 victoria(s) - ("$(( 100 * $v4 / $total_partidas ))"%)"
                            
                            echo -e "${CYAN}Datos de las partidas con empate en PV máximo:${RESET}"

                            
                            awk -F'|' ' 
                            {
                                
                                pv[1] = $9
                                pv[2] = $10
                                pv[3] = $11
                                pv[4] = $12
                                
                                
                                max_pv = $5
                                
                                
                                empates = 0
                                for (i=1; i<=4; i++) {
                                    if (pv[i] == max_pv) {
                                        empates++
                                    }
                                }
                                
                                
                                if (empates >= 2) {
                                    print $0
                                }
                            }
                            END {
                                if (empates == 0) {
                                    print "No hay partidas con empate en PV"
                                }
                            }' "$LOG"

                            
                            echo -e "${CYAN}PV promedio del ganador:${RESET}"
                            awk -F'|' '$8!=0 {ganador=$8; pv=$(8+ganador); sum+=pv; count++} END {print int(sum/count) " PV"}' "$LOG"
                            
                            
                        fi
                        ;;
                    j|J)
                        echo -e "${MAGENTA}=== INICIANDO EL DUELO ===${RESET}"

                        JUGADORES=$(grep "^JUGADORES=" "$CONFIG_FILE" | cut -d'=' -f2)
                        PV=$(grep "^PV=" "$CONFIG_FILE" | cut -d'=' -f2)
                        ESTRATEGIA=$(grep "^ESTRATEGIA=" "$CONFIG_FILE" | cut -d'=' -f2)
                        MAXIMO=$(grep "^MAXIMO=" "$CONFIG_FILE" | cut -d'=' -f2)
                        LOG=$(grep "^LOG=" "$CONFIG_FILE" | cut -d'=' -f2)
                        JUGADORES_VIVOS=$JUGADORES    
                        CANTIDAD_JUGADORES_SIN_CARTAS=0
                        llegado_al_maximo=0
                        CARTAS_JUGADAS=0
                        crear_arrays_jugadores
                        SECONDS=0
                        while [ "$JUGADORES_VIVOS" -gt 1 ] && \
                            [ "$CANTIDAD_JUGADORES_SIN_CARTAS" -lt "$JUGADORES" ] && \
                            [ "$llegado_al_maximo" -eq 0 ]; do
                            for ((turno=1; turno<=$JUGADORES; turno++)); do
                                if [[ ${JUGADOR_VIVO[$turno]} -eq 1 && ${ACABADO_CARTAS[$turno]} -eq 0  ]]; then
                                    mostrar_mapa $JUGADORES
                                    echo -e "${AZUL}--- Turno del Jugador $turno ---${RESET}"
                                    mostrar_cartas $turno
                                    if [ "$turno" -eq 1 ]; then
                                        
                                        carta_elegida=$( validar_numero "¿Qué carta usas? (1-${CANTIDAD_CARTAS[1]}): " 1 ${CANTIDAD_CARTAS[1]} )   
                                    else
                                        
                                        if [ "$ESTRATEGIA" -eq 1 ]; then
                                            carta_elegida=$(escoger_carta_segun_valor "ataque" "$turno" "ataque")
                                        elif [ "$ESTRATEGIA" -eq 2 ]; then
                                            carta_elegida=$(escoger_carta_segun_valor "defensa" "$turno" "Curación")
                                        else
                                            carta_elegida=$(num_random "${CANTIDAD_CARTAS[$turno]}")
                                        fi
                                    fi                
                                    
                                    
                                    read -ra baraja_actual <<< "${JUGADORES_CARTAS[$turno]}"
                                    carta_idx=${baraja_actual[$((carta_elegida - 1))]}

                                    
                                    tipo_carta=${CARTA_TIPO[$((carta_idx + 1))]}
                                    
                                    if [ "$tipo_carta" == "ataque" ]; then
                                        if [ "$turno" -eq 1 ]; then    
                                            flag=0
                                            while [ "$flag" -eq 0 ]; do
                                                read -p "¿A quién atacas? " jugador_objetivo
                                                if ! [[ "$jugador_objetivo" =~ ^[0-9]+$ ]]; then
                                                    echo -e "${RED}Error: Debes introducir un número${RESET}"
                                                elif (( jugador_objetivo < 1 || jugador_objetivo > JUGADORES )); then
                                                    echo -e "${RED}Error: El jugador debe estar entre 1 y $JUGADORES${RESET}"
                                                elif (( jugador_objetivo == turno )); then
                                                    echo -e "${RED}Error: No puedes atacarte a ti mismo${RESET}"
                                                elif (( JUGADOR_VIVO[$jugador_objetivo] == 0 )); then
                                                    echo -e "${RED}Error: Ese jugador ya está muerto${RESET}"
                                                else
                                                    flag=1
                                                fi
                                            done 
                                        else 
                                            max_vida_y_escudo=0
                                            jugador_objetivo=1
                                            for ((j=1; j<=JUGADORES; j++)); do
                                                if [ "$j" -ne "$turno" ] && [ "${JUGADOR_VIVO[$j]}" -eq 1 ]; then
                                                    vida_y_escudo=$(( JUGADOR_PV[$j] + JUGADOR_ESCUDO[$j] ))
                                                    if [ "$vida_y_escudo" -gt "$max_vida_y_escudo" ]; then
                                                        max_vida_y_escudo=$vida_y_escudo
                                                        jugador_objetivo=$j
                                                    fi
                                                fi
                                            done
                                            echo -e "${CYAN}¿A quién atacas? $jugador_objetivo${RESET}"  
                                        fi   
                                                                
                                        aplicar_dano "$jugador_objetivo" "${CARTA_VALOR[$((carta_idx + 1))]}" "$turno"
                                    fi       
                                    
                                    if [ "$tipo_carta" == "defensa" ]; then
                                        JUGADOR_ESCUDO[$turno]=$(( JUGADOR_ESCUDO[$turno] + ${CARTA_VALOR[$((carta_idx + 1))]} ))
                                    fi
                                    
                                    if [ "$tipo_carta" == "magia" ]; then
                                        case ${CARTA_NOMBRE[$((carta_idx + 1))]} in
                                            "Contraataque")
                                                JUGADOR_CONTRAATAQUE[$turno]=1
                                                ;;
                                            "Curación")
                                                JUGADOR_PV[$turno]=$(( ${JUGADOR_PV[$turno]} + ${CARTA_VALOR[$((carta_idx + 1))]} ))
                                                if [ ${JUGADOR_PV[$turno]} -ge $MAXIMO ] && [ $MAXIMO -gt 0 ]  ; then
                                                    llegado_al_maximo=$turno
                                                fi
                                                ;;
                                            "Robo de carta")
                                                temp_cartas=(${JUGADORES_CARTAS[$turno]})
                                                    if [ ${#temp_cartas[@]} -gt 5 ]; then
                                                        (( CANTIDAD_CARTAS[$turno]++ ))
                                                        echo -e "${GREEN}Has robado una carta extra!${RESET}" 
                                                        :
                                                    else
                                                        echo -e "${RED}No hay más cartas para robar, pierdes turno :(${RESET}"
                                                    fi
                                            ;;

                                        esac
                                    fi
                                    
                                    sleep 1
                                    eliminar_carta $turno $((carta_elegida - 1))
                                    temp_cartas=(${JUGADORES_CARTAS[$turno]})
                                    if [ ${#temp_cartas[@]} -eq 0 ]; then
                                        echo -e "${AMARILLO}El jugador $turno se ha quedado sin cartas ${RESET}"
                                        ACABADO_CARTAS[$turno]=1
                                        (( CANTIDAD_JUGADORES_SIN_CARTAS++ ))
                                    fi
                                    (( CARTAS_JUGADAS++ ))
                                    
                                    if [ ${#temp_cartas[@]} -le 5 ]; then
                                        CANTIDAD_CARTAS[$turno]=${#temp_cartas[@]} 
                                        
                                    fi
                                    
                                    for ((k=1; k<=$JUGADORES; k++)); do
                                        if [ ${JUGADOR_VIVO[$k]} -eq 1 ] && [ ${JUGADOR_PV[$k]} -le 0 ]; then
                                            JUGADOR_VIVO[$k]=0
                                            JUGADOR_PV[$k]=0
                                            (( JUGADORES_VIVOS -- ))
                                            echo -e "${RED}El Jugador $k ha muerto!${RESET}"
                                        fi
                                    done
                                fi
                            done
                        done 
                        echo -e "${MAGENTA}=== FIN DEL DUELO ===${RESET}"

                        
                        if [ "$JUGADORES_VIVOS" -eq 1 ]; then 
                            for ((i=1; i<=$JUGADORES; i++)); do
                                if [ ${JUGADOR_VIVO[$i]} -eq 1 ]; then
                                    echo -e "${GREEN}¡El Jugador $i es el ganador!${RESET}"
                                    IDX_GANADOR=$i
                                fi
                            done
                            
                        elif [ "$llegado_al_maximo" -gt 0 ]; then 
                            echo -e "${GREEN}¡El Jugador $llegado_al_maximo ha llegado al máximo de PV y es el ganador!${RESET}" 
                            IDX_GANADOR=$llegado_al_maximo
                        else 
                            echo -e "${YELLOW}¡Os habéis quedado todos sin cartas!${RESET}"
                            IDX_GANADOR=0
                            ganador_pv=${JUGADOR_PV[1]}
                            flag_empate=0
                            cantidad_jugadores_empate=1
                            aux=0
                            for ((i=2; i<=$JUGADORES; i++)); do 
                                aux=${JUGADOR_PV[$i]}
                                if [ "$aux" -eq "$ganador_pv" ]; then 
                                    (( cantidad_jugadores_empate++ ))  
                                elif [ "$aux" -lt "$ganador_pv" ]; then 
                                    IDX_GANADOR=$i
                                    ganador_pv=$aux
                                    cantidad_jugadores_empate=1
                                fi
                            done
                            if [ "$cantidad_jugadores_empate" -gt 1 ]; then 
                                echo -e "${YELLOW}¡Ha habido un empate, tiremos los dados a ver quien gana!${RESET}"
                                IDX_GANADOR=1
                                flag_empate=0
                                while [ "$flag_empate" -eq 0 ]; do
                                    puntuacion_max=0
                                    flag_empate=0
                                    for ((i=1; i<=$JUGADORES; i++)); do
                                        if [ "${JUGADOR_PV[$i]}" -eq "$ganador_pv" ] && [ "${JUGADOR_VIVO[$i]}" -eq 1 ] ;then
                                                resultado=$(num_random "$((6 + 1))")
                                                echo "El jugador $i lanza el dado"
                                                lanzar_dado $resultado
                                                resultados_dados[$i]=$resultado
                                                if [ "$resultado" -gt "$puntuacion_max" ];then
                                                    puntuacion_max=$resultado
                                                    JUGADOR_VIVO[$IDX_GANADOR]=0
                                                    IDX_GANADOR=$i
                                                    flag_empate=1
                                                    
                                                elif [ "$resultado" -eq "$puntuacion_max" ]; then
                                                    flag_empate=0
                                                fi
                                        fi
                                        sleep 1
                                    done
                                    if [ "$flag_empate" -eq 0 ]; then
                                        echo -e "${YELLOW}¡Ha habido un empate en el dado, volvamos a tirar!${RESET}"
                                        read -p "Presiona Enter para continuar..."
                                    fi
                                    
                                    clear
                                done
                                echo -e "${GREEN}¡El Jugador $IDX_GANADOR es el ganador!${RESET}"
                            fi
                            
                        fi
                        guardar_partida_log "$IDX_GANADOR"
                        
                        ;;    
                    s|S)  

                        exit 0

                        ;;

                        

                    *)    

                        echo "Opción no válida"

                        ;;
                esac
                read -p "Presiona Enter para continuar..."
                clear

                done