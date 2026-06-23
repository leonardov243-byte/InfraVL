# InfraVL

Infraestructura como código sobre AWS, definida y desplegada completamente con Terraform.

## Descripción

InfraVL es un proyecto de infraestructura en la nube que demuestra una arquitectura completa de tres capas con alta disponibilidad, escalado automático y observabilidad integrada. Toda la infraestructura se crea, modifica y destruye exclusivamente mediante código — sin un solo clic en la consola de AWS.

**Demo en vivo:** `http://<ip-publica-de-la-instancia>` *(se obtiene como output al ejecutar `terraform apply`)*

## Arquitectura

```
Internet
   |
   v
Internet Gateway
   |
   v
Subred Publica
   |-- EC2 (servidor web)
   |-- Auto Scaling Group (1-4 instancias)
         |
         v
   CloudWatch (metricas de CPU)
         |-- > 70% --> Escala hacia arriba + notifica por SNS
         |-- < 20% --> Escala hacia abajo

Subred Privada
   |-- RDS MySQL (sin acceso publico, solo desde el Security Group de EC2)

EventBridge (cada 15 minutos)
   |
   v
Lambda (lee metricas de CloudWatch)
   |
   v
SNS --> Email con resumen periodico
```

## Servicios de AWS utilizados

| Servicio | Proposito |
|---|---|
| VPC | Red privada con subredes publicas y privadas |
| EC2 | Servidor web (Apache) |
| Auto Scaling Group | Escalado automatico de instancias segun demanda |
| RDS (MySQL) | Base de datos relacional, aislada en subred privada |
| CloudWatch | Metricas y alarmas de CPU |
| SNS | Notificaciones por correo electronico |
| Lambda | Funcion que genera un resumen periodico del estado del sistema |
| EventBridge | Disparador programado (cada 15 minutos) para la funcion Lambda |

## Estructura del proyecto

```
InfraVL/
|-- providers.tf      Declaracion de providers de Terraform (AWS, local, archive)
|-- vpc.tf             VPC, subredes publicas/privadas, Internet Gateway, tablas de rutas
|-- ec2.tf              Security Group, instancia EC2, pagina web servida por user_data
|-- rds.tf               Subnet group, Security Group y base de datos MySQL
|-- autoscaling.tf        Launch Template, Auto Scaling Group, politicas y alarmas de CloudWatch
|-- sns.tf                 Topico SNS y suscripcion por correo
|-- lambda.tf               Funcion Lambda, IAM Role, EventBridge
|-- .gitignore               Archivos excluidos del control de versiones
```

## Seguridad

- La base de datos RDS no tiene acceso publico (`publicly_accessible = false`) y vive en una subred privada sin ruta a Internet.
- El Security Group de RDS solo permite trafico entrante desde el Security Group de la instancia EC2, nunca desde una IP o rango abierto.
- Las credenciales sensibles (contraseña de base de datos, email de notificaciones) se declaran como variables de Terraform y se solicitan en tiempo de ejecucion. Nunca quedan escritas en el codigo fuente.
- El usuario raiz de AWS no se utiliza para operaciones diarias; toda la infraestructura se gestiona mediante un usuario IAM con permisos administrativos.

## Como desplegarlo

### Requisitos previos

- Terraform >= 1.0
- AWS CLI configurado con credenciales validas (`aws configure`)
- Una cuenta de AWS con permisos suficientes para crear los recursos listados

### Pasos

```bash
git clone https://github.com/tu-usuario/InfraVL.git
cd InfraVL

terraform init
terraform plan
terraform apply
```

Durante el `apply`, Terraform solicitara:
- Una contraseña para el usuario administrador de la base de datos
- Un correo electronico donde recibir las notificaciones de SNS

Al finalizar, Terraform mostrara la URL publica del servidor como output.

**Importante:** revisa tu correo despues del primer `apply` y confirma la suscripcion de SNS, o las alertas nunca llegaran.

### Para destruir la infraestructura

```bash
terraform destroy
```

## Notas

Este proyecto fue construido de forma incremental como parte de un proceso de aprendizaje practico de AWS y Terraform, resolviendo en el camino problemas reales de configuracion (permisos IAM, compatibilidad de AMIs, gestion de credenciales, providers adicionales para Lambda).

El codigo es publico. Observaciones, correcciones y critica tecnica son bienvenidas.

Leonardo Vieira. 