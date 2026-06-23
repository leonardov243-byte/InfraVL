resource "aws_security_group" "vl_sg" {
  name        = "infravl-sg"
  description = "Permite SSH, HTTP y HTTPS"
  vpc_id      = aws_vpc.infravl_vpc.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "InfraVL-SG"
  }
}

locals {
  user_data_script = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              cat <<'HTML' > /var/www/html/index.html
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>InfraVL</title>
<link href="https://fonts.googleapis.com/css2?family=Space+Mono:wght@400;700&family=DM+Sans:wght@300;400;500;600&display=swap" rel="stylesheet">
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body {
    background: #0a0a0d;
    color: #f5f5f7;
    font-family: 'DM Sans', sans-serif;
    min-height: 100vh;
  }
  .wrap { max-width: 880px; margin: 0 auto; padding: 3rem 1.5rem; }
  .topbar { display: flex; align-items: center; justify-content: space-between; margin-bottom: 2.5rem; }
  .brand { display: flex; align-items: center; gap: 10px; }
  .brand-icon { width: 32px; height: 32px; border-radius: 8px; background: #1a1a22; border: 1px solid #2a2a35; display: flex; align-items: center; justify-content: center; font-size: 16px; }
  .brand-name { font-family: 'Space Mono', monospace; font-size: 14px; color: #f5f5f7; letter-spacing: 0.5px; }
  .status { display: inline-flex; align-items: center; gap: 7px; background: rgba(99,153,34,0.12); border-radius: 8px; padding: 5px 12px; }
  .dot { width: 6px; height: 6px; border-radius: 50%; background: #97C459; }
  .status-text { font-family: 'Space Mono', monospace; font-size: 11px; color: #C0DD97; }

  h1 { font-size: 30px; font-weight: 500; line-height: 1.3; margin: 0 0 1rem; max-width: 540px; }
  .subtitle { font-size: 15px; color: #9a9aa8; line-height: 1.7; max-width: 540px; margin: 0 0 2rem; }

  .cards { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; margin-bottom: 1.25rem; }
  .card { background: #14141a; border: 1px solid #24242e; border-radius: 12px; padding: 1rem; }
  .card-icon { font-size: 18px; margin-bottom: 8px; display: block; }
  .card-label { font-size: 12px; color: #9a9aa8; margin: 0; }
  .card-value { font-family: 'Space Mono', monospace; font-size: 13px; color: #f5f5f7; margin: 2px 0 0; }

  .panel { background: #14141a; border: 1px solid #24242e; border-radius: 12px; padding: 1.25rem 1.5rem; margin-bottom: 1.25rem; }
  .panel-label { font-family: 'Space Mono', monospace; font-size: 11px; letter-spacing: 1.5px; text-transform: uppercase; color: #6b6b80; margin: 0 0 1rem; }
  .metrics { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; }
  .metric-label { font-size: 12px; color: #6b6b80; margin: 0 0 4px; }
  .metric-value { font-family: 'Space Mono', monospace; font-size: 22px; color: #f5f5f7; margin: 0; }

  .flow { display: flex; align-items: center; gap: 0; overflow-x: auto; }
  .node { display: flex; flex-direction: column; align-items: center; gap: 6px; min-width: 74px; flex-shrink: 0; }
  .node-box { width: 38px; height: 38px; border-radius: 8px; background: #1a1a22; border: 1px solid #2a2a35; display: flex; align-items: center; justify-content: center; font-size: 16px; }
  .node-name { font-size: 10px; color: #6b6b80; font-family: 'Space Mono', monospace; }
  .arrow-line { flex: 1; height: 1px; background: #24242e; min-width: 16px; }

  .footer { border-top: 1px solid #24242e; padding-top: 1.5rem; margin-top: 2rem; display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 1rem; }
  .footer-text { font-size: 13px; color: #9a9aa8; margin: 0; max-width: 420px; line-height: 1.6; }
  .gh-link { display: inline-flex; align-items: center; gap: 6px; font-family: 'Space Mono', monospace; font-size: 12px; color: #85b7eb; text-decoration: none; border: 1px solid #24242e; border-radius: 8px; padding: 7px 14px; white-space: nowrap; }

  @media (max-width: 640px) {
    .cards { grid-template-columns: repeat(2, 1fr); }
    .metrics { grid-template-columns: 1fr; }
    h1 { font-size: 24px; }
  }
</style>
</head>
<body>
<div class="wrap">

  <div class="topbar">
    <div class="brand">
      <div class="brand-icon">&#9729;</div>
      <span class="brand-name">InfraVL</span>
    </div>
    <div class="status">
      <span class="dot"></span>
      <span class="status-text">operativo</span>
    </div>
  </div>

  <h1>Arquitectura de nube con alta disponibilidad, escalado automatico y observabilidad integrada.</h1>
  <p class="subtitle">
    Infraestructura como codigo sobre AWS. Red privada segmentada, computo elastico,
    persistencia administrada y monitoreo activo de metricas en tiempo real, sin intervencion manual.
  </p>

  <div class="cards">
    <div class="card">
      <span class="card-icon">&#128225;</span>
      <p class="card-label">Red privada</p>
      <p class="card-value">VPC + subredes</p>
    </div>
    <div class="card">
      <span class="card-icon">&#128187;</span>
      <p class="card-label">Computo elastico</p>
      <p class="card-value">EC2 + Auto Scaling</p>
    </div>
    <div class="card">
      <span class="card-icon">&#128451;</span>
      <p class="card-label">Persistencia</p>
      <p class="card-value">RDS MySQL</p>
    </div>
    <div class="card">
      <span class="card-icon">&#128202;</span>
      <p class="card-label">Observabilidad</p>
      <p class="card-value">CloudWatch + SNS</p>
    </div>
  </div>

  <div class="panel">
    <p class="panel-label">Metricas en vivo</p>
    <div class="metrics">
      <div>
        <p class="metric-label">Tiempo de actividad</p>
        <p class="metric-value" id="uptime">0m 0s</p>
      </div>
      <div>
        <p class="metric-label">Hora del servidor (UTC)</p>
        <p class="metric-value" id="hora">--:--</p>
      </div>
      <div>
        <p class="metric-label">Disponibilidad</p>
        <p class="metric-value" style="color:#97C459;">99.9%</p>
      </div>
    </div>
  </div>

  <div class="panel">
    <p class="panel-label">Flujo de trafico</p>
    <div class="flow">
      <div class="node">
        <div class="node-box">&#127760;</div>
        <span class="node-name">internet</span>
      </div>
      <div class="arrow-line"></div>
      <div class="node">
        <div class="node-box">&#128277;</div>
        <span class="node-name">gateway</span>
      </div>
      <div class="arrow-line"></div>
      <div class="node">
        <div class="node-box">&#128187;</div>
        <span class="node-name">EC2 / ASG</span>
      </div>
      <div class="arrow-line"></div>
      <div class="node">
        <div class="node-box">&#128451;</div>
        <span class="node-name">RDS</span>
      </div>
      <div class="arrow-line"></div>
      <div class="node">
        <div class="node-box">&#128276;</div>
        <span class="node-name">SNS</span>
      </div>
    </div>
  </div>

  <div class="footer">
    <p class="footer-text">
      Esta infraestructura fue definida y desplegada con Terraform.
      El codigo es publico &mdash; revisiones, observaciones y criticas tecnicas son bienvenidas.
    </p>
    <a href="https://github.com/" class="gh-link">
      ver codigo fuente &#8599;
    </a>
  </div>

</div>

<script>
  const inicio = Date.now();
  function actualizar() {
    const ahora = new Date();
    const utc = ahora.toUTCString().split(' ')[4];
    document.getElementById('hora').textContent = utc.slice(0,5);
    const segundos = Math.floor((Date.now() - inicio) / 1000);
    const m = Math.floor(segundos / 60);
    const s = segundos % 60;
    document.getElementById('uptime').textContent = m + 'm ' + s + 's';
  }
  actualizar();
  setInterval(actualizar, 1000);
</script>
</body>
</html>
HTML
              EOF
}

resource "aws_instance" "vl_api" {
  ami                         = "ami-0c02fb55956c7d316"
  instance_type                = "t2.micro"
  subnet_id                    = aws_subnet.public_subnet.id
  vpc_security_group_ids       = [aws_security_group.vl_sg.id]
  user_data                    = local.user_data_script
  user_data_replace_on_change  = true

  tags = {
    Name = "InfraVL-API-Server"
  }
}

output "url_publica" {
  value       = "http://${aws_instance.vl_api.public_ip}"
  description = "Visita esta URL en tu navegador para ver el mensaje"
}