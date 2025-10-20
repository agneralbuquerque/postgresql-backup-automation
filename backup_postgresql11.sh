#!/bin/bash

# ============================================================================
# SCRIPT DE BACKUP POSTGRESQL 11
# ============================================================================
#
# Descrição: Script automatizado para backup de banco PostgreSQL 11 com:
#            - Compressão automática
#            - Verificação de integridade (MD5)
#            - Rotação de backups antigos
#            - Notificações (Email e Zabbix - opcional)
#            - Logs detalhados
#            - Execução apenas em dias úteis (segunda a sexta)
#
# Autor: Agner Albuquerque
# Versão: 2.0.0
# Data: Janeiro 2024
# Licença: MIT
#
# ============================================================================

# ============================================================================
# SEÇÃO 1: CONFIGURAÇÕES DO BANCO DE DADOS
# ============================================================================

# Informações do servidor PostgreSQL
PG_HOST="ip_banco"                          # IP ou hostname do servidor PostgreSQL
PG_PORT="5432"                              # Porta do PostgreSQL (padrão: 5432)
PG_USER="postgres"                          # Usuário do PostgreSQL
PG_PASSWORD="senha_banco"                   # Senha do PostgreSQL
PG_DATABASE="nome_banco"                    # Nome do banco de dados

# Caminho do executável pg_dump (ajuste conforme sua instalação)
PG_DUMP_PATH="/usr/pgsql-11/bin/pg_dump"    # Caminho completo do pg_dump

# ============================================================================
# SEÇÃO 2: CONFIGURAÇÕES DE BACKUP
# ============================================================================

# Diretórios
BACKUP_DIR="/backup/postgresql"             # Diretório onde os backups serão salvos
LOG_FILE="/var/log/postgresql_backup.log"   # Arquivo de log

# Formato do backup
# Opções: custom (recomendado), plain, directory, tar
BACKUP_FORMAT="custom"                      # Formato custom permite restore seletivo

# Retenção de backups
RETENTION_DAYS=7                            # Dias para manter backups antigos

# Prefixo do arquivo de backup
BACKUP_PREFIX="backup_postgresql"           # Prefixo para os arquivos de backup

# ============================================================================
# SEÇÃO 3: CONFIGURAÇÕES DE AGENDAMENTO
# ============================================================================

# Executar apenas em dias úteis (1=segunda, 5=sexta)
ENABLE_WEEKDAY_ONLY=true                    # true = apenas dias úteis, false = todos os dias
WEEKDAY_START=1                             # Dia inicial (1 = segunda-feira)
WEEKDAY_END=5                               # Dia final (5 = sexta-feira)

# ============================================================================
# SEÇÃO 4: CONFIGURAÇÕES DE NOTIFICAÇÃO - EMAIL (OPCIONAL)
# ============================================================================

# Habilitar notificações por email
ENABLE_EMAIL=false                          # true = habilita, false = desabilita

# Configurações de email
EMAIL_TO="seu-email@exemplo.com"            # Email destinatário
EMAIL_FROM="backup@exemplo.com"             # Email remetente
SMTP_SERVER="smtp.exemplo.com"              # Servidor SMTP
SMTP_PORT="587"                             # Porta SMTP (587 para TLS, 465 para SSL)
SMTP_USER="seu-usuario"                     # Usuário SMTP
SMTP_PASSWORD="sua-senha"                   # Senha SMTP

# ============================================================================
# SEÇÃO 5: CONFIGURAÇÕES DE NOTIFICAÇÃO - ZABBIX (OPCIONAL)
# ============================================================================

# Habilitar notificações para Zabbix
ENABLE_ZABBIX=false                         # true = habilita, false = desabilita

# Configurações do Zabbix
ZABBIX_SERVER="endereço_IP"                 # IP do servidor Zabbix
ZABBIX_PORT="10051"                         # Porta do Zabbix (padrão: 10051)
ZABBIX_HOSTNAME="hostname"                  # Hostname configurado no Zabbix
ZABBIX_ITEM_KEY="backup.status"             # Chave do item no Zabbix

# ============================================================================
# SEÇÃO 6: CONFIGURAÇÕES AVANÇADAS
# ============================================================================

# Opções adicionais do pg_dump
PG_DUMP_OPTIONS="--blobs --verbose"         # Opções extras (--blobs, --verbose, etc)

# Verificação de integridade
ENABLE_INTEGRITY_CHECK=true                 # Verificar integridade com MD5

# Compressão
ENABLE_COMPRESSION=true                     # Comprimir backup com tar.gz

# ============================================================================
# NÃO MODIFICAR ABAIXO DESTA LINHA (LÓGICA DO SCRIPT)
# ============================================================================

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variáveis de data/hora
CURRENT_DATE=$(date +"%d%m%Y%H%M")
CURRENT_DATETIME=$(date +"%Y-%m-%d %H:%M:%S")
CURRENT_WEEKDAY=$(date +"%u")

# Nomes dos arquivos
BACKUP_FILE="${BACKUP_DIR}/${BACKUP_PREFIX}_${CURRENT_DATE}"
BACKUP_FILE_COMPRESSED="${BACKUP_FILE}.tar.gz"

# Exportar senha do PostgreSQL
export PGPASSWORD="${PG_PASSWORD}"

# ============================================================================
# FUNÇÕES AUXILIARES
# ============================================================================

# Função para registrar no arquivo de log
log() {
    local level="$1"
    local message="$2"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[${timestamp}] [${level}] ${message}" | tee -a "${LOG_FILE}"
}

# Função para enviar notificação para o Zabbix
notify_zabbix() {
    if [ "${ENABLE_ZABBIX}" = true ]; then
        local status="$1"
        echo "${ZABBIX_HOSTNAME} ${ZABBIX_ITEM_KEY} ${status}" | \
            zabbix_sender -z "${ZABBIX_SERVER}" -p "${ZABBIX_PORT}" -i - >> "${LOG_FILE}" 2>&1
        log "INFO" "Notificação enviada para Zabbix: status=${status}"
    fi
}

# Função para enviar e-mail de notificação
send_email() {
    if [ "${ENABLE_EMAIL}" = true ]; then
        local subject="$1"
        local body="$2"

        echo "${body}" | mailx -v \
            -s "${subject}" \
            -S smtp="${SMTP_SERVER}:${SMTP_PORT}" \
            -S smtp-auth=login \
            -S smtp-user="${SMTP_USER}" \
            -S smtp-auth-password="${SMTP_PASSWORD}" \
            -S ssl-verify=ignore \
            -S from="${EMAIL_FROM}" \
            "${EMAIL_TO}" >> "${LOG_FILE}" 2>&1

        log "INFO" "Email enviado: ${subject}"
    fi
}

# Função para verificar se é dia útil
is_weekday() {
    if [ "${ENABLE_WEEKDAY_ONLY}" = true ]; then
        if [ "${CURRENT_WEEKDAY}" -ge "${WEEKDAY_START}" ] && [ "${CURRENT_WEEKDAY}" -le "${WEEKDAY_END}" ]; then
            return 0  # É dia útil
        else
            return 1  # Não é dia útil
        fi
    else
        return 0  # Executar todos os dias
    fi
}

# Função para criar diretório se não existir
ensure_directory() {
    if [ ! -d "$1" ]; then
        mkdir -p "$1"
        log "INFO" "Diretório criado: $1"
    fi
}

# Função para calcular hash MD5
calculate_md5() {
    local file="$1"
    if [ -f "${file}" ]; then
        md5sum "${file}" 2>&1 | awk '{print $1}'
    else
        echo ""
    fi
}

# ============================================================================
# VALIDAÇÕES INICIAIS
# ============================================================================

log "INFO" "=========================================="
log "INFO" "Iniciando script de backup PostgreSQL 11"
log "INFO" "=========================================="
log "INFO" "Banco de dados: ${PG_DATABASE}"
log "INFO" "Servidor: ${PG_HOST}:${PG_PORT}"
log "INFO" "Data/Hora: ${CURRENT_DATETIME}"

# Verificar se é dia útil
if ! is_weekday; then
    log "INFO" "Backup não será executado - não é dia útil (dia da semana: ${CURRENT_WEEKDAY})"
    notify_zabbix 2
    send_email "Backup PostgreSQL - Não Executado" \
        "O backup não foi executado pois hoje não é dia útil.\nDia da semana: ${CURRENT_WEEKDAY}"
    exit 0
fi

# Criar diretórios se não existirem
ensure_directory "${BACKUP_DIR}"
ensure_directory "$(dirname "${LOG_FILE}")"

# Verificar se pg_dump existe
if [ ! -f "${PG_DUMP_PATH}" ]; then
    log "ERROR" "pg_dump não encontrado em: ${PG_DUMP_PATH}"
    notify_zabbix 1
    send_email "Backup PostgreSQL - ERRO" \
        "ERRO: pg_dump não encontrado em ${PG_DUMP_PATH}"
    exit 1
fi

# ============================================================================
# EXECUÇÃO DO BACKUP
# ============================================================================

log "INFO" "Iniciando dump do banco de dados..."
BACKUP_START_TIME=$(date +%s)

# Executar pg_dump
"${PG_DUMP_PATH}" \
    --host="${PG_HOST}" \
    --port="${PG_PORT}" \
    --username="${PG_USER}" \
    --format="${BACKUP_FORMAT}" \
    ${PG_DUMP_OPTIONS} \
    --file="${BACKUP_FILE}" \
    "${PG_DATABASE}" >> "${LOG_FILE}" 2>&1

DUMP_EXIT_CODE=$?
BACKUP_END_TIME=$(date +%s)
BACKUP_DURATION=$((BACKUP_END_TIME - BACKUP_START_TIME))

if [ ${DUMP_EXIT_CODE} -ne 0 ]; then
    log "ERROR" "Falha ao executar pg_dump (código de saída: ${DUMP_EXIT_CODE})"
    notify_zabbix 1
    send_email "Backup PostgreSQL - FALHOU" \
        "ERRO: Falha ao executar pg_dump.\nCódigo de saída: ${DUMP_EXIT_CODE}\nVerifique o log: ${LOG_FILE}"
    exit 1
fi

log "INFO" "Dump concluído com sucesso (duração: ${BACKUP_DURATION}s)"

# Verificar se o arquivo foi criado
if [ ! -f "${BACKUP_FILE}" ]; then
    log "ERROR" "Arquivo de backup não foi criado: ${BACKUP_FILE}"
    notify_zabbix 1
    send_email "Backup PostgreSQL - FALHOU" \
        "ERRO: Arquivo de backup não foi criado.\nArquivo esperado: ${BACKUP_FILE}"
    exit 1
fi

BACKUP_SIZE=$(du -h "${BACKUP_FILE}" | cut -f1)
log "INFO" "Arquivo de backup criado: ${BACKUP_FILE} (${BACKUP_SIZE})"

# ============================================================================
# VERIFICAÇÃO DE INTEGRIDADE
# ============================================================================

if [ "${ENABLE_INTEGRITY_CHECK}" = true ]; then
    log "INFO" "Calculando hash MD5 do arquivo original..."
    HASH_BEFORE=$(calculate_md5 "${BACKUP_FILE}")

    if [ -z "${HASH_BEFORE}" ]; then
        log "ERROR" "Falha ao calcular hash MD5 do arquivo original"
        notify_zabbix 1
        send_email "Backup PostgreSQL - FALHOU" \
            "ERRO: Falha ao calcular hash MD5 do arquivo original."
        exit 1
    fi

    log "INFO" "Hash MD5 original: ${HASH_BEFORE}"
fi

# ============================================================================
# COMPRESSÃO
# ============================================================================

if [ "${ENABLE_COMPRESSION}" = true ]; then
    log "INFO" "Comprimindo arquivo de backup..."
    COMPRESS_START_TIME=$(date +%s)

    cd "$(dirname "${BACKUP_FILE}")" && \
        tar -czf "${BACKUP_FILE_COMPRESSED}" "$(basename "${BACKUP_FILE}")" >> "${LOG_FILE}" 2>&1

    COMPRESS_EXIT_CODE=$?
    COMPRESS_END_TIME=$(date +%s)
    COMPRESS_DURATION=$((COMPRESS_END_TIME - COMPRESS_START_TIME))

    if [ ${COMPRESS_EXIT_CODE} -ne 0 ]; then
        log "ERROR" "Falha ao comprimir arquivo (código de saída: ${COMPRESS_EXIT_CODE})"
        notify_zabbix 1
        send_email "Backup PostgreSQL - FALHOU" \
            "ERRO: Falha ao comprimir arquivo de backup.\nCódigo de saída: ${COMPRESS_EXIT_CODE}"
        exit 1
    fi

    log "INFO" "Compressão concluída (duração: ${COMPRESS_DURATION}s)"

    # Verificar se arquivo comprimido foi criado
    if [ ! -f "${BACKUP_FILE_COMPRESSED}" ]; then
        log "ERROR" "Arquivo comprimido não foi criado: ${BACKUP_FILE_COMPRESSED}"
        notify_zabbix 1
        send_email "Backup PostgreSQL - FALHOU" \
            "ERRO: Arquivo comprimido não foi criado."
        exit 1
    fi

    COMPRESSED_SIZE=$(du -h "${BACKUP_FILE_COMPRESSED}" | cut -f1)
    log "INFO" "Arquivo comprimido criado: ${BACKUP_FILE_COMPRESSED} (${COMPRESSED_SIZE})"

    # Verificar integridade após compressão
    if [ "${ENABLE_INTEGRITY_CHECK}" = true ]; then
        log "INFO" "Verificando integridade após compressão..."

        # Extrair e calcular hash
        TEMP_EXTRACT_DIR="${BACKUP_DIR}/temp_verify_$$"
        mkdir -p "${TEMP_EXTRACT_DIR}"

        tar -xzf "${BACKUP_FILE_COMPRESSED}" -C "${TEMP_EXTRACT_DIR}" >> "${LOG_FILE}" 2>&1
        HASH_AFTER=$(calculate_md5 "${TEMP_EXTRACT_DIR}/$(basename "${BACKUP_FILE}")")

        # Limpar diretório temporário
        rm -rf "${TEMP_EXTRACT_DIR}"

        if [ "${HASH_BEFORE}" = "${HASH_AFTER}" ]; then
            log "INFO" "Verificação de integridade: OK"
            log "INFO" "Hash MD5 antes:  ${HASH_BEFORE}"
            log "INFO" "Hash MD5 depois: ${HASH_AFTER}"
        else
            log "ERROR" "Verificação de integridade: FALHOU"
            log "ERROR" "Hash MD5 antes:  ${HASH_BEFORE}"
            log "ERROR" "Hash MD5 depois: ${HASH_AFTER}"
            notify_zabbix 1
            send_email "Backup PostgreSQL - FALHOU" \
                "ERRO: Verificação de integridade falhou.\nHash antes: ${HASH_BEFORE}\nHash depois: ${HASH_AFTER}"
            exit 1
        fi
    fi

    # Remover arquivo original não comprimido
    log "INFO" "Removendo arquivo original não comprimido..."
    rm -f "${BACKUP_FILE}"
    log "INFO" "Arquivo original removido"
fi

# ============================================================================
# ROTAÇÃO DE BACKUPS ANTIGOS
# ============================================================================

log "INFO" "Removendo backups antigos (mais de ${RETENTION_DAYS} dias)..."

DELETED_LOG="${BACKUP_DIR}/deleted_backups.log"
DELETED_COUNT=$(find "${BACKUP_DIR}" -type f -name "${BACKUP_PREFIX}_*" -mtime +${RETENTION_DAYS} | wc -l)

if [ ${DELETED_COUNT} -gt 0 ]; then
    find "${BACKUP_DIR}" -type f -name "${BACKUP_PREFIX}_*" -mtime +${RETENTION_DAYS} | \
        tee -a "${DELETED_LOG}" | xargs rm -f
    log "INFO" "Removidos ${DELETED_COUNT} backup(s) antigo(s)"
else
    log "INFO" "Nenhum backup antigo para remover"
fi

# ============================================================================
# FINALIZAÇÃO
# ============================================================================

TOTAL_DURATION=$(($(date +%s) - BACKUP_START_TIME))

log "INFO" "=========================================="
log "INFO" "Backup concluído com sucesso!"
log "INFO" "=========================================="
log "INFO" "Arquivo final: ${BACKUP_FILE_COMPRESSED}"
log "INFO" "Tamanho: ${COMPRESSED_SIZE}"
log "INFO" "Duração total: ${TOTAL_DURATION}s"
log "INFO" "=========================================="

# Notificar sucesso
notify_zabbix 0
send_email "Backup PostgreSQL - Sucesso" \
    "Backup concluído com sucesso!\n\nDetalhes:\n- Banco: ${PG_DATABASE}\n- Arquivo: ${BACKUP_FILE_COMPRESSED}\n- Tamanho: ${COMPRESSED_SIZE}\n- Duração: ${TOTAL_DURATION}s\n- Data/Hora: ${CURRENT_DATETIME}"

# Limpar variável de senha
unset PGPASSWORD

exit 0
        
        log_message "SUCCESS" "Dump concluído: $db_name"
        
        # Se formato plain, comprimir
        if [ "$BACKUP_FORMAT" = "plain" ]; then
            log_message "INFO" "Comprimindo: $db_name"
            if gzip -"$COMPRESSION_LEVEL" "$backup_file"; then
                backup_file="${backup_file}.gz"
                log_message "SUCCESS" "Compressão concluída: $db_name"
            else
                log_message "ERROR" "Falha na compressão: $db_name"
                BACKUP_SUCCESS=false
                return 1
            fi
        fi
        
        # Verificar tamanho do arquivo
        local file_size=$(du -sh "$backup_file" | cut -f1)
        log_message "INFO" "Tamanho do backup: $file_size"
        
        BACKUP_RESULTS="${BACKUP_RESULTS}\n✓ $db_name - $file_size"
        return 0
    else
        log_message "ERROR" "Falha no backup: $db_name"
        BACKUP_SUCCESS=false
        BACKUP_RESULTS="${BACKUP_RESULTS}\n✗ $db_name - Falha no backup"
        rm -rf "$backup_file"
        return 1
    fi
}

# Função para copiar backups para destinos
copy_to_destinations() {
    log_message "INFO" "Copiando backups para destinos..."
    
    # Copiar para destino local
    if [ -d "$LOCAL_BACKUP_DIR" ]; then
        log_message "INFO" "Copiando para: $LOCAL_BACKUP_DIR"
        if cp -rf "${BACKUP_DIR}"/*_${TIMESTAMP}* "$LOCAL_BACKUP_DIR/" 2>> "$LOG_FILE"; then
            log_message "SUCCESS" "Cópia local concluída"
        else
            log_message "ERROR" "Falha na cópia local"
        fi
    fi
    
    # Copiar para rede
    if [ -d "$NETWORK_BACKUP_DIR" ]; then
        log_message "INFO" "Copiando para rede: $NETWORK_BACKUP_DIR"
        if cp -rf "${BACKUP_DIR}"/*_${TIMESTAMP}* "$NETWORK_BACKUP_DIR/" 2>> "$LOG_FILE"; then
            log_message "SUCCESS" "Cópia para rede concluída"
        else
            log_message "ERROR" "Falha na cópia para rede"
        fi
    fi
}

# Função para limpar backups antigos
cleanup_old_backups() {
    log_message "INFO" "Limpando backups antigos (>${RETENTION_DAYS} dias)..."
    
    local deleted_count=0
    
    for dir in "$BACKUP_DIR" "$LOCAL_BACKUP_DIR" "$NETWORK_BACKUP_DIR"; do
        if [ -d "$dir" ]; then
            # Remover arquivos
            local old_files=$(find "$dir" -name "*_[0-9]*" -type f -mtime +${RETENTION_DAYS})
            if [ -n "$old_files" ]; then
                local count=$(echo "$old_files" | wc -l)
                echo "$old_files" | xargs rm -f
                deleted_count=$((deleted_count + count))
                log_message "INFO" "Removidos $count arquivo(s) de: $dir"
            fi
            
            # Remover diretórios (formato directory)
            local old_dirs=$(find "$dir" -name "*_[0-9]*" -type d -mtime +${RETENTION_DAYS})
            if [ -n "$old_dirs" ]; then
                local count=$(echo "$old_dirs" | wc -l)
                echo "$old_dirs" | xargs rm -rf
                deleted_count=$((deleted_count + count))
                log_message "INFO" "Removidos $count diretório(s) de: $dir"
            fi
        fi
    done
    
    if [ $deleted_count -eq 0 ]; then
        log_message "INFO" "Nenhum backup antigo para remover"
    fi
}

# Função para enviar notificação por email
send_email_notification() {
    if [ "$ENABLE_EMAIL" = false ]; then
        return 0
    fi
    
    log_message "INFO" "Enviando notificação por email..."
    
    local status_text
    if [ "$BACKUP_SUCCESS" = true ]; then
        status_text="SUCESSO ✓"
    else
        status_text="FALHA ✗"
    fi
    
    local email_body="Relatório de Backup PostgreSQL 11
    
Servidor: $(hostname)
Data/Hora: $DATE_FORMAT
Status: $status_text

Bancos de Dados:
$BACKUP_RESULTS

Formato: $BACKUP_FORMAT
Diretório de Backup: $BACKUP_DIR
Log: $LOG_FILE

---
Este é um email automático do sistema de backup.
"
    
    if command -v mail &> /dev/null; then
        echo "$email_body" | mail -s "$EMAIL_SUBJECT - $status_text" "$EMAIL_TO"
        log_message "SUCCESS" "Email enviado"
    elif command -v sendmail &> /dev/null; then
        echo -e "Subject: $EMAIL_SUBJECT - $status_text\n\n$email_body" | sendmail "$EMAIL_TO"
        log_message "SUCCESS" "Email enviado via sendmail"
    else
        log_message "WARNING" "Comando de email não encontrado (mail/sendmail)"
    fi
}

# ============================================================================
# SCRIPT PRINCIPAL
# ============================================================================

main() {
    log_message "INFO" "========================================"
    log_message "INFO" "INÍCIO DO BACKUP POSTGRESQL 11"
    log_message "INFO" "========================================"
    
    # Verificar pré-requisitos
    if ! check_prerequisites; then
        log_message "ERROR" "Pré-requisitos não atendidos. Abortando."
        exit 1
    fi
    
    # Tempo de início
    local start_time=$(date +%s)
    
    # Backup de globals (roles)
    backup_globals
    
    # Obter lista de bancos de dados
    local databases=$(get_databases)
    local db_count=$(echo "$databases" | wc -w)
    
    log_message "INFO" "Bancos de dados para backup: $db_count"
    
    # Fazer backup de cada banco
    for db in $databases; do
        backup_database "$db"
    done
    
    # Tempo de fim
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    local duration_formatted=$(printf '%02d:%02d:%02d' $((duration/3600)) $((duration%3600/60)) $((duration%60)))
    
    log_message "INFO" "Tempo total de backup: $duration_formatted"
    
    # Copiar para destinos
    copy_to_destinations
    
    # Limpar backups antigos
    cleanup_old_backups
    
    # Enviar notificação
    send_email_notification
    
    # Limpar variável de senha
    unset PGPASSWORD
    
    # Finalização
    log_message "INFO" "========================================"
    if [ "$BACKUP_SUCCESS" = true ]; then
        log_message "SUCCESS" "BACKUP CONCLUÍDO COM SUCESSO"
        log_message "INFO" "========================================"
        exit 0
    else
        log_message "ERROR" "BACKUP CONCLUÍDO COM ERROS"
        log_message "INFO" "========================================"
        exit 1
    fi
}

# Executar script principal
main "$@"
