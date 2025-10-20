    # Preferir um binário pg_dump declarado (PG_DUMP_PATH) ou localizar no PATH
    local pg_dump_bin="${PG_DUMP_PATH:-}"
    if [ -z "$pg_dump_bin" ]; then
        pg_dump_bin=$(command -v pg_dump 2>/dev/null || true)
    fi

    if [ -z "$pg_dump_bin" ] || [ ! -x "$pg_dump_bin" ]; then
        log_message "ERROR" "pg_dump não encontrado ou não executável: ${PG_DUMP_PATH:-(não informado)}"
        return 1
    fi

    # Montar opções em array (mais seguro contra espaços/quotes)
    local -a pg_dump_opts_arr
    pg_dump_opts_arr=( -h "$PG_HOST" -p "$PG_PORT" -U "$PG_USER" )

    # Formato específico
    if [ "$BACKUP_FORMAT" = "custom" ]; then
        pg_dump_opts_arr+=( -Fc -Z "$COMPRESSION_LEVEL" )
    elif [ "$BACKUP_FORMAT" = "directory" ]; then
        pg_dump_opts_arr+=( -Fd )
        backup_file="${BACKUP_DIR}/${db_name}_${TIMESTAMP}"
        mkdir -p "$backup_file"
    elif [ "$BACKUP_FORMAT" = "tar" ]; then
        pg_dump_opts_arr+=( -Ft )
    else
        pg_dump_opts_arr+=( -Fp )
    fi

    # Incluir opções adicionais do usuário (PG_DUMP_OPTIONS)
    if [ -n "${PG_DUMP_OPTIONS:-}" ]; then
        # Quebra a string em palavras respeitando separação por espaços
        read -r -a _extra_opts <<< "$PG_DUMP_OPTIONS"
        for _opt in "${_extra_opts[@]}"; do
            pg_dump_opts_arr+=( "$_opt" )
        done
    fi

    # Executar pg_dump (continuação da linha com o nome do DB e redirecionamento
    # fica na parte seguinte do script, conforme o trecho original)
    if "$pg_dump_bin" "${pg_dump_opts_arr[@]}" \
        --verbose \
        --no-owner \
        --no-acl \
        "$db_name" > "$backup_file" 2>> "$LOG_FILE"; then
        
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
