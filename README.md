# Learn Terraform - AWS PostgreSQL Setup

Este projeto demonstra como usar Terraform para criar uma infraestrutura AWS com PostgreSQL rodando em Docker.

## Arquitetura

- **VPC** personalizada com subnet pública
- **EC2 instance** (t2.micro) com Docker e Docker Compose
- **Security Group** com portas abertas para SSH e PostgreSQL
- **PostgreSQL** rodando em container Docker na porta 5432

## Recursos Criados

### Rede
- VPC com CIDR `10.0.0.0/16`
- Internet Gateway para acesso externo
- Subnet pública `10.0.1.0/24`
- Route table configurada

### Segurança
- Security Group com regras:
  - SSH (porta 22) - acesso de qualquer IP
  - PostgreSQL (porta 5432) - acesso de qualquer IP
  - HTTP (porta 80) - acesso de qualquer IP
  - Tráfego de saída liberado

### Compute
- EC2 instance com Amazon Linux 2
- Docker e Docker Compose instalados automaticamente
- PostgreSQL container configurado via docker-compose

## Como Usar

### 1. Pré-requisitos
```bash
# Instalar Terraform
brew install terraform  # macOS
# ou baixar de https://terraform.io

# Configurar credenciais AWS (recomendado usar AWS CLI)
aws configure
```

### 2. Deploy da Infraestrutura
```bash
# Inicializar Terraform
terraform init

# Ver o plano de execução
terraform plan

# Aplicar as mudanças
terraform apply
```

### 3. Conectar na Instância
```bash
# SSH (você precisará de uma key pair configurada)
ssh -i sua_chave.pem ec2-user@<IP_PUBLICO>

# O IP público será mostrado no output do terraform apply
```

### 4. Iniciar PostgreSQL
```bash
# Dentro da instância EC2
cd /home/ec2-user
docker-compose up -d

# Verificar se está rodando
docker ps
```

### 5. Conectar no PostgreSQL
```bash
# De qualquer lugar (usando o IP público)
psql -h <IP_PUBLICO> -U postgres -d mydb
# Password: postgres123

# Ou usando um cliente gráfico como DBeaver, pgAdmin, etc.
```

## Configurações do PostgreSQL

- **Database:** mydb
- **Usuário:** postgres
- **Senha:** postgres123
- **Porta:** 5432
- **Volume:** dados persistidos em `postgres_data`

## Comandos Úteis

```bash
# Ver recursos criados
terraform show

# Destruir tudo
terraform destroy

# Ver outputs (como IP público)
terraform output

# Formatar arquivos .tf
terraform fmt

# Validar configuração
terraform validate
```

## Estrutura dos Arquivos

```
.
├── main.tf          # Configuração principal do Terraform
└── README.md        # Esta documentação
```

## Melhorias para Produção

⚠️ **Este setup é para estudos apenas!** Para produção considere:

- Usar AWS Secrets Manager para senhas
- Restringir Security Group a IPs específicos
- Usar RDS ao invés de PostgreSQL em EC2
- Configurar backup automático
- Usar HTTPS/SSL
- Implementar monitoring e logging
- Usar múltiplas AZs para alta disponibilidade

## Custos

Com t2.micro (elegível para free tier), o custo será mínimo ou zero se você estiver no período gratuito da AWS.

## Troubleshooting

### Container não iniciou
```bash
# Ver logs do container
docker-compose logs postgres

# Reiniciar
docker-compose restart postgres
```

### Conexão recusada
- Verificar se Security Group permite porta 5432
- Confirmar se container está rodando (`docker ps`)
- Testar conexão local primeiro (`psql -h localhost`)

### SSH não funciona
- Configurar key pair na instância EC2
- Verificar se Security Group permite porta 22