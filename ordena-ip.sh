#!/usr/bin/env bash
#
# ordena_ips.sh - Recebe uma lista de IPs, converte para decimal,
# ordena numericamente e converte de volta para IP.
#
# Uso:
#   ./ordena_ips.sh arquivo.txt        # lê de um arquivo (um IP por linha)
#   cat arquivo.txt | ./ordena_ips.sh  # lê da entrada padrão
#   ./ordena_ips.sh -u arquivo.txt     # remove duplicados
#   ./ordena_ips.sh -v arquivo.txt     # mostra também o valor decimal

set -euo pipefail

unico=0
verbose=0

while getopts ":uvh" opt; do
    case $opt in
        u) unico=1 ;;
        v) verbose=1 ;;
        h)
            sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Opção inválida: -$OPTARG" >&2
            exit 1
            ;;
    esac
done
shift $((OPTIND - 1))

# Converte IP (a.b.c.d) para decimal
ip_para_decimal() {
    local o1 o2 o3 o4
    IFS=. read -r o1 o2 o3 o4 <<< "$1"
    # 10# força base decimal (evita que 010 seja lido como octal)
    echo $(( (10#$o1 << 24) + (10#$o2 << 16) + (10#$o3 << 8) + 10#$o4 ))
}

# Converte decimal para IP (a.b.c.d)
decimal_para_ip() {
    local n=$1
    echo "$(( (n >> 24) & 255 )).$(( (n >> 16) & 255 )).$(( (n >> 8) & 255 )).$(( n & 255 ))"
}

# Valida formato IPv4 e faixa de cada octeto (0-255)
ip_valido() {
    local ip=$1 o
    [[ $ip =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || return 1
    local IFS=.
    for o in $ip; do
        (( 10#$o <= 255 )) || return 1
    done
    return 0
}

# Lê do arquivo informado ou da entrada padrão
entrada="${1:--}"
if [[ $entrada != "-" && ! -r $entrada ]]; then
    echo "Erro: não foi possível ler '$entrada'" >&2
    exit 1
fi

decimais=()
while IFS= read -r linha || [[ -n $linha ]]; do
    ip="${linha//[[:space:]]/}"          # remove espaços e \r
    [[ -z $ip ]] && continue             # ignora linhas vazias
    if ip_valido "$ip"; then
        decimais+=("$(ip_para_decimal "$ip")")
    else
        echo "Aviso: IP inválido ignorado: '$ip'" >&2
    fi
done < <(cat -- "$entrada")

if (( ${#decimais[@]} == 0 )); then
    echo "Nenhum IP válido encontrado." >&2
    exit 1
fi

# Ordena numericamente
opcoes_sort=(-n)
(( unico )) && opcoes_sort+=(-u)

while read -r n; do
    if (( verbose )); then
        printf '%-15s %s\n' "$(decimal_para_ip "$n")" "$n"
    else
        decimal_para_ip "$n"
    fi
done < <(printf '%s\n' "${decimais[@]}" | sort "${opcoes_sort[@]}")