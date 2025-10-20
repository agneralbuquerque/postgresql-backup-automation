# Contribuindo para Database Backup Scripts Collection

Primeiramente, obrigado por considerar contribuir para este projeto! 🎉

Este documento fornece diretrizes para contribuir com o projeto. Seguir estas diretrizes ajuda a comunicar que você respeita o tempo dos desenvolvedores que gerenciam e desenvolvem este projeto open source.

## 📋 Índice

- [Código de Conduta](#código-de-conduta)
- [Como Posso Contribuir?](#como-posso-contribuir)
- [Diretrizes de Desenvolvimento](#diretrizes-de-desenvolvimento)
- [Processo de Pull Request](#processo-de-pull-request)
- [Padrões de Código](#padrões-de-código)
- [Reportando Bugs](#reportando-bugs)
- [Sugerindo Melhorias](#sugerindo-melhorias)

## 📜 Código de Conduta

Este projeto e todos os participantes são regidos por um código de conduta. Ao participar, espera-se que você mantenha este código. Por favor, reporte comportamentos inaceitáveis.

### Nossos Padrões

- Usar linguagem acolhedora e inclusiva
- Respeitar pontos de vista e experiências diferentes
- Aceitar críticas construtivas graciosamente
- Focar no que é melhor para a comunidade
- Mostrar empatia com outros membros da comunidade

## 🤝 Como Posso Contribuir?

### Reportando Bugs

Antes de criar um relatório de bug, verifique se o problema já não foi reportado. Se você encontrar um problema fechado que parece ser o mesmo que você está experimentando, abra um novo problema e inclua um link para o original.

**Como Submeter um Bom Relatório de Bug:**

- Use um título claro e descritivo
- Descreva os passos exatos para reproduzir o problema
- Forneça exemplos específicos
- Descreva o comportamento observado e o comportamento esperado
- Inclua screenshots se relevante
- Inclua detalhes sobre sua configuração:
  - Versão do sistema operacional
  - Versão do banco de dados
  - Versão do PowerShell/Bash
  - Qualquer outra informação relevante

### Sugerindo Melhorias

Melhorias incluem novas funcionalidades e pequenas melhorias em funcionalidades existentes.

**Como Submeter uma Boa Sugestão de Melhoria:**

- Use um título claro e descritivo
- Forneça uma descrição passo a passo da melhoria sugerida
- Forneça exemplos específicos para demonstrar os passos
- Descreva o comportamento atual e explique qual comportamento você esperava ver
- Explique por que esta melhoria seria útil

### Contribuindo com Código

#### Seu Primeiro Código?

Não tem certeza por onde começar? Você pode começar procurando por issues marcadas com:

- `good first issue` - issues que devem requerer apenas algumas linhas de código
- `help wanted` - issues que podem ser um pouco mais envolvidas

#### Pull Requests

1. Fork o repositório
2. Crie uma branch a partir de `main`:
   ```bash
   git checkout -b feature/minha-nova-feature
   ```
3. Faça suas alterações
4. Teste suas alterações completamente
5. Commit suas mudanças:
   ```bash
   git commit -m "feat: adiciona nova funcionalidade X"
   ```
6. Push para sua branch:
   ```bash
   git push origin feature/minha-nova-feature
   ```
7. Abra um Pull Request

## 🛠️ Diretrizes de Desenvolvimento

### Estrutura do Projeto

```
script_mssql/
├── scripts/
│   ├── mssql/          # Scripts SQL Server
│   ├── mysql/          # Scripts MySQL
│   ├── postgresql/     # Scripts PostgreSQL
│   └── proxmox/        # Scripts Proxmox
├── docs/               # Documentação
├── examples/           # Exemplos de configuração
└── .github/            # Configurações GitHub
```

### Adicionando um Novo Script

1. Crie o script no diretório apropriado
2. Siga os padrões de código (veja abaixo)
3. Adicione documentação inline completa
4. Crie um README.md específico no diretório
5. Adicione exemplos de uso
6. Atualize o README.md principal
7. Teste completamente em ambiente de desenvolvimento

### Testando

Antes de submeter um PR, certifique-se de:

- ✅ Testar o script em ambiente de desenvolvimento
- ✅ Verificar se todas as funcionalidades funcionam
- ✅ Testar cenários de erro
- ✅ Verificar logs gerados
- ✅ Testar notificações por email
- ✅ Verificar rotação de backups
- ✅ Testar restauração dos backups

## 📝 Padrões de Código

### PowerShell

```powershell
# Use PascalCase para funções
function Invoke-DatabaseBackup {
    param(
        [Parameter(Mandatory=$true)]
        [string]$DatabaseName
    )
    
    # Código aqui
}

# Use comentários descritivos
# Indentação: 4 espaços
# Use cmdlets aprovados (Get-*, Set-*, New-*, etc)
```

### Bash

```bash
# Use snake_case para funções
backup_database() {
    local db_name=$1
    
    # Código aqui
}

# Use comentários descritivos
# Indentação: 4 espaços
# Use aspas duplas para variáveis: "$variable"
# Sempre verificar códigos de saída
```

### Documentação

- Todos os scripts devem ter um cabeçalho com:
  - Descrição
  - Autor
  - Versão
  - Data
  - Requisitos
  - Exemplos de uso
  
- Funções devem ter comentários explicando:
  - O que fazem
  - Parâmetros
  - Valor de retorno
  - Exemplos (se aplicável)

### Mensagens de Commit

Usamos [Conventional Commits](https://www.conventionalcommits.org/):

```
<tipo>(<escopo>): <descrição>

[corpo opcional]

[rodapé opcional]
```

**Tipos:**
- `feat`: Nova funcionalidade
- `fix`: Correção de bug
- `docs`: Apenas documentação
- `style`: Formatação, ponto e vírgula faltando, etc
- `refactor`: Refatoração de código
- `test`: Adicionando testes
- `chore`: Manutenção

**Exemplos:**
```
feat(mssql): adiciona suporte a backup diferencial
fix(mysql): corrige erro na rotação de backups
docs(readme): atualiza instruções de instalação
```

## 🔄 Processo de Pull Request

1. **Antes de Submeter:**
   - Atualize o README.md com detalhes das mudanças
   - Atualize a documentação relevante
   - Certifique-se de que o código segue os padrões
   - Teste completamente suas mudanças

2. **Submetendo o PR:**
   - Preencha o template de PR completamente
   - Referencie issues relacionadas
   - Inclua screenshots se relevante
   - Descreva suas mudanças em detalhes

3. **Após Submeter:**
   - Responda a comentários e feedback
   - Faça alterações solicitadas
   - Mantenha o PR atualizado com a branch main

4. **Aprovação:**
   - PRs precisam de pelo menos 1 aprovação
   - Todos os checks devem passar
   - Conflitos devem ser resolvidos

## 🐛 Reportando Bugs

Use o template de issue para bugs:

```markdown
**Descrição do Bug**
Uma descrição clara e concisa do bug.

**Para Reproduzir**
Passos para reproduzir o comportamento:
1. Execute o script '...'
2. Com as configurações '...'
3. Veja o erro

**Comportamento Esperado**
O que você esperava que acontecesse.

**Screenshots**
Se aplicável, adicione screenshots.

**Ambiente:**
 - OS: [e.g. Windows Server 2019]
 - Versão do DB: [e.g. SQL Server 2019]
 - Versão do Script: [e.g. 2.0]

**Contexto Adicional**
Qualquer outra informação sobre o problema.
```

## 💡 Sugerindo Melhorias

Use o template de issue para features:

```markdown
**A feature está relacionada a um problema?**
Uma descrição clara do problema. Ex: Sempre fico frustrado quando [...]

**Descreva a solução que você gostaria**
Uma descrição clara e concisa do que você quer que aconteça.

**Descreva alternativas que você considerou**
Uma descrição de soluções ou features alternativas.

**Contexto Adicional**
Qualquer outro contexto ou screenshots sobre a feature.
```

## 📚 Recursos Adicionais

- [Como criar um Pull Request](https://help.github.com/articles/creating-a-pull-request/)
- [Conventional Commits](https://www.conventionalcommits.org/)
- [Markdown Guide](https://www.markdownguide.org/)

## ❓ Dúvidas?

Não hesite em abrir uma issue com suas dúvidas ou entrar em contato com os mantenedores.

---

**Obrigado por contribuir! 🙏**

Sua contribuição, não importa quão pequena, faz diferença!
