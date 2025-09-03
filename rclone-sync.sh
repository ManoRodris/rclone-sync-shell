#!/usr/bin/env bash
#
# Script para sincronizar uma pasta local com um serviço de nuvem usando Rclone
#
# -------------------------------------------------------------------------------------------------------------------------- #
# ------------------------------------------------ VARIÁVEIS------------------------------------------------- #

DIR_ORIGEM="$HOME/ProjetoSO/Teste" #<-- Diretório local que será sincronizado

DIR_DESTINO="megadrive:/"         #<-- Serviço de nuvem configurado no rclone (nesse caso o MEGA, por meio do remote 'megadrive')

DIR_MONTAGEM="$HOME/ProjetoSO/Drive"      #<-- Pasta local onde o drive remoto será montado (ele deve estar vazio)

VERDE="\033[32;1m"   #<-- Códigos de cores para saída no terminal
AMARELO="\033[33;1m"
VERMELHO="\033[31;1m"
SEMCOR="\033[0m"


LOG="$(date +%m%Y)"                     #<-- Nome do log com mês+ano
ARQUIVO_LOG="rcl-$LOG.log"              #<-- Arquivo de log
MENSAGEM_LOG="#$(date "+%A, %d %B %Y")#" #<-- Data legível para inserir nos logs

MENU="                                  
  $0 [-OPÇÃO]
    
    -s  Sincronizar o dispositivo
    -d  Montar o dispositivo
    -l  Listar arquivos
    -v  Verificar arquivos
    -i  Informações de armazenamento
    -a  Agendar sincronização e/ou montagem
    -m  Ver o manual do rclone
    -c  Configurar o rclone
    -u  Atualizar o rclone
    -h  Ajuda deste menu
"                                       #<-- Texto exibido com orientações para o usuário quando o script for executado
AJUDA="
    $0 [-h] [--help]
    
        -s  Sincroniza os arquivos da nuvem <---> máquina local
        -d  Monta o drive na sua máquina local
        -l  Lista os arquivos e diretórios da nuvem
        -v  Verifica diferenças entra a nuvem e a máquina local
        -i  Exibe informações de armazenamento da nuvem (espaço total, usado, livre)
        -a  Agenda a sincronização e/ou a montagem com a ferramenta crontab
        -m  Exibe o manual do rclone
        -c  Configura o rclone para a nuvem
        -u  Atualiza o rclone para versão mais recente
        -h, --help  Exibe esta tela de ajuda e sai
"                                     #<-- Ajuda detalhada para cada opção
#
# -------------------------------------------------------------------------------------------------------------------------- #
# ------------------------------------------------- TESTES -------------------------------------------------- # 
# Verifica se o curl está instalado
[ ! -x "$(which curl)" ] && {
  echo -e "\n${AMARELO}Verificando dependências...\n${SEMCOR}"
  echo -e "Precisamos instalar o ${VERDE}Curl${SEMCOR}\n"
  sudo apt install curl -y
}

# Verifica se o rclone está instalado
[ ! -x "$(which rclone)" ] && {
  echo -e "\n${AMARELO}Instalação do rclone\n"${SEMCOR}
  curl -O https://downloads.rclone.org/rclone-current-linux-amd64.deb
  sudo apt install ./rclone-current-linux-amd64.deb -y && sudo apt -f install
  rm rclone-current-linux-amd64.deb
}
#
# -------------------------------------------------------------------------------------------------------------------------- #
# ------------------------------------------------- FUNÇÕES ------------------------------------------------- #
Agendar () { crontab -e && exit; } #<-- Abre o crontab para o usuário agendar sincronizações ou montagens automáticas.

Atualizar() { 
  if [ "$(curl -s https://downloads.rclone.org/version.txt)" == "$(rclone version | grep rclone)" ]; then
    echo -e "$(rclone version | grep rclone)\n"
    echo -e "Sua versão é a mais recente\n" && exit 0
  else
    echo -e "Existe uma versão mais recente no repositório"
    echo -e "\nDeseja atualizar para a versão mais recente? [s/n]"
    read resposta
    case "$resposta" in
      Sim|sim|s|S) curl -O https://downloads.rclone.org/rclone-current-linux-amd64.deb
                   sudo apt install ./rclone-current-linux-amd64.deb -y && sudo apt -f install
                   rm rclone-current-linux-amd64.deb
                   echo -e "\nrclone atualizado com sucesso\n" && exit 0 ;;
      Nao|nao|n|N) exit 1                                                ;;
                *) echo "Selecione 'sim' ou 'nao'"                       ;;
    esac
  fi
} #<-- Verifica se existe uma versão mais recente do Rclone no site oficial, se houver, pergunta ao usuário se deseja atualizar.

Configurar () { rclone config && clear && exit; } #<-- Abre o wizard de configuração do Rclone com orientações acerca da ferramenta.

Informacao () { rclone about "$DIR_DESTINO" && exit; } #<-- Mostra informações sobre o armazenamento remoto (espaço total, usado, livre).

Listar () { rclone tree "$DIR_DESTINO" && exit; } #<-- Lista os arquivos e pastas do serviço em forma de árvore.

Manual () { man rclone && exit; } #<-- Abre o manual do Rclone no terminal.

Montar () {
  rclone mount "$DIR_DESTINO" "$DIR_MONTAGEM" &
  echo -e "${SEMCOR}Drive montado em: ${VERDE}"$DIR_MONTAGEM"\n" && tput sgr0
  exit 0
} #<-- Monta o serviço de nuvem como se fosse uma pasta local, acessível pelo explorador de arquivos.

Verificar () { 
  rclone check "$DIR_ORIGEM" "$DIR_DESTINO" --download 
  exit
} #<-- Compara os arquivos locais e na nuvem.

Sincronizar () { 
  echo "$MENSAGEM_LOG" >> "$HOME/ProjetoSO/Logs/$ARQUIVO_LOG"
  rclone -vP sync --progress "$DIR_ORIGEM" "$DIR_DESTINO" --log-file="$HOME/ProjetoSO/Logs/$ARQUIVO_LOG"
  Verifica_status
} #<-- Faz a sincronização do diretório local para a nuvem, salva logs detalhados no diretório Logs e chama a função Verifica_status.

Verifica_status () {
  tail "$HOME/ProjetoSO/Logs/$ARQUIVO_LOG" | grep "ERROR" 
  if [ ! $? -eq 0 ]; then
    echo -e "\n${VERDE}Sincronização concluída com sucesso. \n" && tput sgr0 && exit 0
  else
    echo -e "\n${VERMELHO}Erros encontrados. Verifique o arquivo $ARQUIVO_LOG. \n
    " && tput sgr0 && exit 1
  fi
} #<-- Lê o log mais recente, para verificar se houve algum erro durante a sincronização.
#
# -------------------------------------------------------------------------------------------------------------------------- #
# ------------------------------------------------- EXECUÇÃO ------------------------------------------------ #
echo -e "\n Sincronização com rclone \n $MENU"
while [ -n "$1" ]; do
  case "$1" in
    -a) clear && echo -e "${AMARELO}Agendamento da sincronização \n" && tput sgr0
        Agendar
     ;; 
    -c) clear && echo -e "${AMARELO}Configuração do rclone \n" && tput sgr0
        Configurar
     ;;
    -d) clear && echo -e "${AMARELO}Montagem do dispositivo remoto \n"
        Montar
     ;;
    -h | --help) echo -e "${AMARELO}$AJUDA \n" && tput sgr0 && exit 0        
     ;;  
    -i) clear && echo -e "${AMARELO}Informações de armazenamento \n" && tput sgr0
        Informacao
     ;;  
    -l) clear && echo -e "${AMARELO}Listar arquivos e diretórios \n" && tput sgr0
        Listar
     ;;
    -m) clear && Manual
     ;;
    -s) clear && echo -e "${AMARELO}Sincronizar na nuvem \n" && tput sgr0
        Sincronizar
     ;;
    -u) clear && echo -e "${AMARELO}Atualização do Rclone\n" && tput sgr0
        Atualizar
     ;;
    -v) clear && echo -e "${AMARELO}Verificação de arquivos \n" && tput sgr0
        Verificar     
     ;;    
     *) echo -e "${VERMELHO}Opção inválida. Digite $0 [-OPÇÃO] \n" && tput sgr0
        exit 1
     ;;   
  esac #<-- Interpreta os argumentos passados inicialmente.
done  
# -------------------------------------------------------------------------------------------------------------------------- #