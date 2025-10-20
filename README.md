# 🐘 Scripts de Backup PostgreSQL

Scripts automatizados para backup de bancos de dados PostgreSQL 11, 12, 13, 14, 15 e 16.

## 📋 Conteúdo

- `backup_postgresql11.sh` - Script de backup para PostgreSQL 11
- `backup_postgresql13.sh` - Script de backup para PostgreSQL 13+

## 🔧 Requisitos

### Sistema Operacional
- Linux (Ubuntu, Debian, CentOS, RHEL)
- macOS

### Software Necessário

```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install -y postgresql-client gzip mailutils

# CentOS/RHEL
sudo yum install -y postgresql gzip mailx

# macOS
brew install postgresql gzip
```

## ⚙️ Configuração

### 1. Editar Variáveis do Script

Abra o arquivo apropriado e configure:

```bash
# Configurações do PostgreSQL
PG_HOST="localhost"
PG_PORT="5432"
PG_USER="backup_user"
PG_PASSWORD="sua_senha_aqui"

# Bancos de dados (separados por espaço ou "ALL")
DATABASES="database1 database2 database3"

# Diretórios
BACKUP_DIR="/backup/postgresql"
LOG_FILE="/var/log/postgresql_backup.log"

# Retenção (dias)
RETENTION_DAYS=30

# Formato do backup (custom, plain, directory, tar)
BACKUP_FORMAT="custom"
```

### 2. Criar Usuário de Backup no PostgreSQL

```sql
-- Conectar como postgres
sudo -u postgres psql

-- Criar usuário de backup
CREATE USER backup_user WITH PASSWORD 'SenhaSegura@123';

-- Conceder permissões necessárias
GRANT CONNECT ON DATABASE database_name TO backup_user;

-- Para cada banco, conectar e conceder permissões
\c database_name
GRANT USAGE ON SCHEMA public TO backup_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO backup_user;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO backup_user;

-- Permissões para tabelas futuras
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO backup_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON SEQUENCES TO backup_user;
```

### 3. Configurar Autenticação

Edite o arquivo `pg_hba.conf`:

```bash
# Localizar arquivo
sudo find /etc/postgresql -name pg_hba.conf

# Editar arquivo
sudo nano /etc/postgresql/13/main/pg_hba.conf

# Adicionar linha (ajuste conforme necessário)
local   all   backup_user   md5
host    all   backup_user   127.0.0.1/32   md5
```

Reinicie o PostgreSQL:

```bash
sudo systemctl restart postgresql
```

### 4. Configurar Arquivo .pgpass (Opcional)

Para evitar senha no script:

```bash
# Criar arquivo .pgpass
echo "localhost:5432:*:backup_user:SenhaSegura@123" > ~/.pgpass

# Ajustar permissões
chmod 600 ~/.pgpass
```

### 5. Criar Diretórios

```bash
# Criar diretório de backup
sudo mkdir -p /backup/postgresql
sudo chown $USER:$USER /backup/postgresql

# Criar diretório de logs
sudo mkdir -p /var/log
sudo touch /var/log/postgresql_backup.log
sudo chown $USER:$USER /var/log/postgresql_backup.log
```

### 6. Tornar Script Executável

```bash
chmod +x backup_postgresql*.sh
```

## 🚀 Uso

### Execução Manual

```bash
# PostgreSQL 11
./backup_postgresql11.sh

# PostgreSQL 13+
./backup_postgresql13.sh

# Com sudo (se necessário)
sudo ./backup_postgresql13.sh
```

### Agendamento com Cron

```bash
# Editar crontab
crontab -e

# Backup diário às 2h
0 2 * * * /opt/scripts/postgresql/backup_postgresql13.sh >> /var/log/pg_backup_cron.log 2>&1

# Backup a cada 6 horas
0 */6 * * * /opt/scripts/postgresql/backup_postgresql13.sh >> /var/log/pg_backup_cron.log 2>&1

# Backup semanal completo (domingo às 3h)
0 3 * * 0 /opt/scripts/postgresql/backup_postgresql13.sh >> /var/log/pg_backup_cron.log 2>&1
```

## 📊 Funcionalidades

### ✅ Múltiplos Formatos de Backup

#### Custom Format (Recomendado)
```bash
BACKUP_FORMAT="custom"
```
- Formato comprimido
- Permite restore seletivo
- Melhor para grandes bancos

#### Plain SQL
```bash
BACKUP_FORMAT="plain"
```
- Arquivo SQL legível
- Fácil de editar
- Compatível com qualquer versão

#### Directory Format
```bash
BACKUP_FORMAT="directory"
```
- Backup paralelo
- Mais rápido para grandes bancos
- Permite restore paralelo

#### Tar Format
```bash
BACKUP_FORMAT="tar"
```
- Arquivo único comprimido
- Não permite restore paralelo

### 🗜️ Compressão
- Compressão automática (exceto plain)
- Reduz significativamente o tamanho

### 🔄 Rotação Automática
- Remove backups antigos
- Configurável via `RETENTION_DAYS`

### 📧 Notificações
- Email ao completar
- Notificação de erros

### 📝 Logs Detalhados
- Registro completo de operações
- Timestamps para auditoria

### 🔒 Backup de Roles
- Backup de usuários e permissões
- Arquivo separado de roles

## 📁 Estrutura de Arquivos

### Custom Format
```
/backup/postgresql/
├── database1_2024-01-15_02-00.backup
├── database2_2024-01-15_02-00.backup
├── roles_2024-01-15_02-00.sql
└── globals_2024-01-15_02-00.sql
```

### Plain Format
```
/backup/postgresql/
├── database1_2024-01-15_02-00.sql.gz
├── database2_2024-01-15_02-00.sql.gz
└── roles_2024-01-15_02-00.sql
```

## 🧪 Testando Backup

### Verificar Integridade (Custom Format)

```bash
# Listar conteúdo do backup
pg_restore -l /backup/postgresql/database1_2024-01-15_02-00.backup | head -n 20

# Verificar se não há erros
pg_restore --list /backup/postgresql/database1_2024-01-15_02-00.backup > /dev/null
echo $?  # Deve retornar 0
```

### Testar Restore

#### Custom Format

```bash
# Criar banco de teste
sudo -u postgres psql -c "CREATE DATABASE test_restore;"

# Restaurar backup
pg_restore -h localhost -U postgres -d test_restore \
    /backup/postgresql/database1_2024-01-15_02-00.backup

# Verificar dados
sudo -u postgres psql test_restore -c "\dt"

# Remover banco de teste
sudo -u postgres psql -c "DROP DATABASE test_restore;"
```

#### Plain Format

```bash
# Criar banco de teste
sudo -u postgres psql -c "CREATE DATABASE test_restore;"

# Restaurar backup
gunzip -c /backup/postgresql/database1_2024-01-15_02-00.sql.gz | \
    sudo -u postgres psql test_restore

# Verificar dados
sudo -u postgres psql test_restore -c "\dt"

# Remover banco de teste
sudo -u postgres psql -c "DROP DATABASE test_restore;"
```

## 🔍 Monitoramento

### Verificar Logs

```bash
# Ver últimas linhas
tail -f /var/log/postgresql_backup.log

# Buscar erros
grep -i error /var/log/postgresql_backup.log

# Ver backups de hoje
grep "$(date +%Y-%m-%d)" /var/log/postgresql_backup.log
```

### Verificar Espaço

```bash
# Espaço usado
du -sh /backup/postgresql/

# Espaço disponível
df -h /backup/postgresql/

# Listar backups por tamanho
ls -lhS /backup/postgresql/
```

### Verificar Tamanho dos Bancos

```sql
-- Conectar ao PostgreSQL
sudo -u postgres psql

-- Ver tamanho de todos os bancos
SELECT 
    datname as database,
    pg_size_pretty(pg_database_size(datname)) as size
FROM pg_database
ORDER BY pg_database_size(datname) DESC;
```

## ⚠️ Troubleshooting

### Erro: "FATAL: password authentication failed"

```bash
# Verificar credenciais
psql -h $PG_HOST -U $PG_USER -d postgres -c "SELECT version();"

# Verificar pg_hba.conf
sudo cat /etc/postgresql/*/main/pg_hba.conf | grep backup_user

# Recarregar configuração
sudo systemctl reload postgresql
```

### Erro: "pg_dump: command not found"

```bash
# Instalar postgresql-client
sudo apt-get install postgresql-client-13  # Ubuntu/Debian
sudo yum install postgresql13              # CentOS/RHEL

# Verificar versão
pg_dump --version
```

### Erro: "Permission denied"

```bash
# Verificar permissões do diretório
ls -la /backup/postgresql/

# Ajustar permissões
sudo chown -R $USER:$USER /backup/postgresql/
chmod 755 /backup/postgresql/
```

### Backup Muito Lento

```bash
# Usar formato directory com jobs paralelos
BACKUP_FORMAT="directory"

# No pg_dump, adicionar:
pg_dump -Fd -j 4  # 4 jobs paralelos
```

### Erro: "out of memory"

```bash
# Aumentar memória disponível
# Editar postgresql.conf
sudo nano /etc/postgresql/13/main/postgresql.conf

# Ajustar parâmetros
shared_buffers = 256MB
work_mem = 16MB
maintenance_work_mem = 128MB

# Reiniciar PostgreSQL
sudo systemctl restart postgresql
```

## 📚 Opções Avançadas

### Backup Apenas de Schema

```bash
pg_dump -h $PG_HOST -U $PG_USER -d $DB_NAME --schema-only -Fc > schema.backup
```

### Backup Apenas de Dados

```bash
pg_dump -h $PG_HOST -U $PG_USER -d $DB_NAME --data-only -Fc > data.backup
```

### Backup de Tabelas Específicas

```bash
pg_dump -h $PG_HOST -U $PG_USER -d $DB_NAME -t table1 -t table2 -Fc > tables.backup
```

### Excluir Tabelas do Backup

```bash
pg_dump -h $PG_HOST -U $PG_USER -d $DB_NAME -T 'logs_*' -Fc > backup.backup
```

### Backup com Compressão Máxima

```bash
pg_dump -h $PG_HOST -U $PG_USER -d $DB_NAME -Fc -Z9 > backup.backup
```

## 🔗 Comparação de Formatos

| Formato   | Compressão | Restore Seletivo | Restore Paralelo | Legível |
|-----------|------------|------------------|------------------|---------|
| custom    | ✅         | ✅               | ✅               | ❌      |
| plain     | ❌*        | ❌               | ❌               | ✅      |
| directory | ✅         | ✅               | ✅               | ❌      |
| tar       | ✅         | ✅               | ❌               | ❌      |

*Plain pode ser comprimido com gzip separadamente

## 🔗 Links Úteis

- [PostgreSQL Backup Documentation](https://www.postgresql.org/docs/current/backup.html)
- [pg_dump Reference](https://www.postgresql.org/docs/current/app-pgdump.html)
- [pg_restore Reference](https://www.postgresql.org/docs/current/app-pgrestore.html)
- [PostgreSQL Security](https://www.postgresql.org/docs/current/security.html)

## 💡 Dicas

1. **Use custom format** para produção (melhor custo-benefício)
2. **Teste restore regularmente** (pelo menos mensalmente)
3. **Backup de roles** é importante para restore completo
4. **Use .pgpass** para evitar senhas em texto plano
5. **Monitore o tamanho** dos backups ao longo do tempo
6. **Considere PITR** (Point-In-Time Recovery) para bancos críticos

---

**Precisa de ajuda?** Abra uma [issue](https://github.com/agneralbuquerque/script_mssql/issues) ou consulte a [documentação principal](../../README.md).
