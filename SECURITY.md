# Política de Segurança

## 🔒 Versões Suportadas

Atualmente, as seguintes versões recebem atualizações de segurança:

| Versão | Suportada          |
| ------ | ------------------ |
| 2.0.x  | :white_check_mark: |
| 1.0.x  | :x:                |

## 🚨 Reportando uma Vulnerabilidade

A segurança dos nossos scripts é levada muito a sério. Se você descobrir uma vulnerabilidade de segurança, por favor, siga estas diretrizes:

### Como Reportar

**NÃO** abra uma issue pública para vulnerabilidades de segurança.

Em vez disso, envie um email para: **agner.albuquerque@example.com**

Inclua as seguintes informações:

- Descrição detalhada da vulnerabilidade
- Passos para reproduzir o problema
- Versões afetadas
- Possível impacto
- Sugestões de correção (se houver)

### O que Esperar

1. **Confirmação**: Você receberá uma confirmação em até 48 horas
2. **Avaliação**: Avaliaremos a vulnerabilidade em até 7 dias
3. **Correção**: Trabalharemos em uma correção prioritariamente
4. **Divulgação**: Coordenaremos a divulgação pública com você

### Processo de Divulgação Responsável

- Manteremos você informado sobre o progresso da correção
- Creditaremos você pela descoberta (se desejar)
- Publicaremos um aviso de segurança após a correção
- Aguardaremos pelo menos 90 dias antes da divulgação pública

## 🛡️ Melhores Práticas de Segurança

### Credenciais

**NUNCA** commite credenciais no repositório:

```powershell
# ❌ ERRADO
$SQLPassword = "minha_senha_123"

# ✅ CORRETO - Use variáveis de ambiente
$SQLPassword = $env:SQL_BACKUP_PASSWORD

# ✅ CORRETO - Use arquivo de configuração local (no .gitignore)
. .\config.local.ps1
```

### Arquivos de Configuração

1. **Use arquivos .local para credenciais:**
   ```powershell
   # config.local.ps1 (no .gitignore)
   $SQLPassword = "senha_segura"
   ```

2. **Mantenha exemplos sem credenciais:**
   ```powershell
   # config.example.ps1 (commitado)
   $SQLPassword = "SUBSTITUA_AQUI"
   ```

### Permissões de Arquivos

#### Windows
```powershell
# Restringir acesso ao arquivo de configuração
$acl = Get-Acl "config.local.ps1"
$acl.SetAccessRuleProtection($true, $false)
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
    $env:USERNAME, "FullControl", "Allow"
)
$acl.AddAccessRule($rule)
Set-Acl "config.local.ps1" $acl
```

#### Linux
```bash
# Restringir permissões
chmod 600 config.local.sh
chown $USER:$USER config.local.sh
```

### Senhas de Criptografia

Use senhas fortes para criptografar backups:

```powershell
# ❌ ERRADO - Senha fraca
$EncryptionPassword = "123456"

# ✅ CORRETO - Senha forte
$EncryptionPassword = "Xk9#mP2$vL8@qR5&nT3!"

# ✅ MELHOR - Gerar senha aleatória
$EncryptionPassword = -join ((48..57) + (65..90) + (97..122) | 
    Get-Random -Count 32 | ForEach-Object {[char]$_})
```

### Email e SMTP

Para Gmail, use **App Passwords** em vez da senha da conta:

1. Ative a verificação em duas etapas
2. Gere uma senha de app em: https://myaccount.google.com/apppasswords
3. Use a senha de app no script

```powershell
# Use App Password, não a senha da conta
$SMTPPassword = "xxxx xxxx xxxx xxxx"  # App Password de 16 dígitos
```

### Conexões de Banco de Dados

#### Use Autenticação Windows quando possível

```powershell
# ✅ PREFERÍVEL - Autenticação Windows
Invoke-Sqlcmd -ServerInstance $ServerName -Query $query

# ⚠️ Use apenas se necessário - Autenticação SQL
Invoke-Sqlcmd -ServerInstance $ServerName `
              -Username $SQLUsername `
              -Password $SQLPassword `
              -Query $query
```

#### Princípio do Menor Privilégio

Crie um usuário específico para backups com apenas as permissões necessárias:

```sql
-- Criar login para backup
CREATE LOGIN backup_user WITH PASSWORD = 'SenhaForte@123!';

-- Criar usuário em cada banco
USE [DatabaseName];
CREATE USER backup_user FOR LOGIN backup_user;

-- Conceder apenas permissão de backup
GRANT BACKUP DATABASE TO backup_user;
GRANT BACKUP LOG TO backup_user;
```

### Armazenamento de Backups

1. **Criptografe backups sensíveis:**
   ```powershell
   # Use senha forte para 7-Zip
   & "C:\Program Files\7-Zip\7z.exe" a -p"$EncryptionPassword" -mhe=on
   ```

2. **Use múltiplos destinos:**
   - Local (para restore rápido)
   - Rede (para redundância)
   - Cloud (para disaster recovery)

3. **Proteja destinos de rede:**
   ```powershell
   # Use credenciais específicas para acesso à rede
   $netCred = New-Object System.Management.Automation.PSCredential(
       "DOMAIN\backup_user", 
       (ConvertTo-SecureString "senha" -AsPlainText -Force)
   )
   New-PSDrive -Name "BackupDrive" -PSProvider FileSystem `
               -Root "\\server\backup" -Credential $netCred
   ```

### Logs

**NÃO** registre informações sensíveis nos logs:

```powershell
# ❌ ERRADO
Add-LogMessage "Conectando com senha: $SQLPassword"

# ✅ CORRETO
Add-LogMessage "Conectando ao servidor $ServerName"
```

### Validação de Entrada

Sempre valide e sanitize entradas:

```powershell
# Validar nome do banco de dados
if ($DatabaseName -notmatch '^[a-zA-Z0-9_]+$') {
    throw "Nome de banco de dados inválido"
}

# Validar caminhos
$BackupDirectory = $BackupDirectory.TrimEnd('\')
if (-not (Test-Path $BackupDirectory)) {
    throw "Diretório de backup não existe"
}
```

## 🔍 Auditoria de Segurança

### Checklist de Segurança

Antes de usar os scripts em produção:

- [ ] Credenciais armazenadas de forma segura
- [ ] Arquivos de configuração no .gitignore
- [ ] Permissões de arquivo apropriadas
- [ ] Usuário de banco com privilégios mínimos
- [ ] Backups criptografados
- [ ] Logs não contêm informações sensíveis
- [ ] Conexões SMTP seguras (TLS/SSL)
- [ ] Destinos de backup protegidos
- [ ] Testes de restore realizados
- [ ] Monitoramento configurado

### Ferramentas de Auditoria

Recomendamos usar:

- **PowerShell Script Analyzer**: Para análise de código PowerShell
  ```powershell
  Install-Module -Name PSScriptAnalyzer
  Invoke-ScriptAnalyzer -Path .\scripts\
  ```

- **ShellCheck**: Para análise de scripts Bash
  ```bash
  shellcheck scripts/**/*.sh
  ```

## 📚 Recursos Adicionais

- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks/)
- [Microsoft Security Best Practices](https://docs.microsoft.com/en-us/security/)
- [PostgreSQL Security](https://www.postgresql.org/docs/current/security.html)
- [MySQL Security](https://dev.mysql.com/doc/refman/8.0/en/security.html)

## 🆘 Suporte

Para questões de segurança não urgentes, você pode:

- Consultar a [documentação](docs/)
- Abrir uma [discussão](https://github.com/agneralbuquerque/script_mssql/discussions)
- Entrar em contato via email

---

**Lembre-se:** A segurança é responsabilidade de todos. Sempre siga as melhores práticas e mantenha seus sistemas atualizados.
