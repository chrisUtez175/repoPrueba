#!/bin/bash

# Script de Instalación Completa HTTPS para Hotel Paradise
# Este script automatiza todos los pasos necesarios para configurar HTTPS

echo "================================================================"
echo "   INSTALACIÓN COMPLETA DE HTTPS - HOTEL PARADISE"
echo "   Este script configurará HTTPS en tu servidor EC2"
echo "================================================================"
echo ""

# Verificar que se ejecute como root
if [ "$EUID" -ne 0 ]; then
    echo "❌ ERROR: Este script debe ejecutarse como root"
    echo "Usa: sudo bash setup-https-complete.sh"
    exit 1
fi

# Colores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${YELLOW}⚠️  IMPORTANTE:${NC} Este script hará los siguientes cambios:"
echo "   1. Generará certificados SSL auto-firmados"
echo "   2. Configurará Nginx para HTTPS (puerto 443)"
echo "   3. Desactivará la configuración HTTP anterior"
echo "   4. Reiniciará Nginx"
echo ""
read -p "¿Deseas continuar? (s/n): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Ss]$ ]]; then
    echo "Instalación cancelada."
    exit 0
fi

echo ""
echo "================================================================"
echo "PASO 1: Generando Certificados SSL"
echo "================================================================"

# Crear directorio SSL
SSL_DIR="/etc/nginx/ssl"
mkdir -p $SSL_DIR

# Generar certificados
CERT_FILE="$SSL_DIR/nginx-selfsigned.crt"
KEY_FILE="$SSL_DIR/nginx-selfsigned.key"

if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
    echo -e "${YELLOW}⚠️  Los certificados ya existen.${NC}"
    read -p "¿Deseas regenerarlos? (s/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        echo "Usando certificados existentes..."
    else
        echo "Regenerando certificados..."
        openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
            -keyout $KEY_FILE \
            -out $CERT_FILE \
            -subj "/C=MX/ST=Morelos/L=Cuernavaca/O=Hotel Paradise/OU=IT Department/CN=52.20.123.250"
    fi
else
    echo "Generando certificados SSL..."
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout $KEY_FILE \
        -out $CERT_FILE \
        -subj "/C=MX/ST=Morelos/L=Cuernavaca/O=Hotel Paradise/OU=IT Department/CN=52.20.123.250"
fi

# Verificar certificados
if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
    chmod 600 $KEY_FILE
    chmod 644 $CERT_FILE
    echo -e "${GREEN}✅ Certificados SSL generados exitosamente${NC}"
    ls -lh $CERT_FILE
    ls -lh $KEY_FILE
else
    echo -e "${RED}❌ ERROR: No se pudieron generar los certificados${NC}"
    exit 1
fi

echo ""
echo "================================================================"
echo "PASO 2: Configurando Nginx para HTTPS"
echo "================================================================"

# Respaldar configuración antigua si existe
if [ -f "/etc/nginx/conf.d/hotel-frontend.conf" ]; then
    echo "Respaldando configuración HTTP anterior..."
    cp /etc/nginx/conf.d/hotel-frontend.conf /etc/nginx/conf.d/hotel-frontend.conf.backup-$(date +%Y%m%d-%H%M%S)
    mv /etc/nginx/conf.d/hotel-frontend.conf /etc/nginx/conf.d/hotel-frontend.conf.disabled
    echo -e "${GREEN}✅ Configuración HTTP respaldada y desactivada${NC}"
fi

# Crear configuración HTTPS
NGINX_CONF="/etc/nginx/conf.d/hotel-frontend-https.conf"

echo "Creando configuración HTTPS..."
cat > $NGINX_CONF <<'EOF'
# Redirigir HTTP a HTTPS
server {
    listen 80;
    server_name _;
    return 301 https://$host$request_uri;
}

# Servidor HTTPS para Frontend
server {
    listen 443 ssl http2;
    server_name _;

    # Certificados SSL
    ssl_certificate /etc/nginx/ssl/nginx-selfsigned.crt;
    ssl_certificate_key /etc/nginx/ssl/nginx-selfsigned.key;

    # Configuración SSL
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers on;
    ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384';
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # Headers de seguridad
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    root /var/www/hotel-frontend;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    location /api/ {
        proxy_pass https://localhost:8443/;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_ssl_verify off;
        proxy_ssl_session_reuse on;
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    location = /sw.js {
        add_header Cache-Control "no-cache, no-store, must-revalidate";
    }

    location = /manifest.json {
        add_header Cache-Control "no-cache, no-store, must-revalidate";
    }
}
EOF

echo -e "${GREEN}✅ Configuración HTTPS creada${NC}"

echo ""
echo "================================================================"
echo "PASO 3: Verificando Configuración de Nginx"
echo "================================================================"

nginx -t

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Configuración de Nginx es válida${NC}"
else
    echo -e "${RED}❌ ERROR: Configuración de Nginx tiene errores${NC}"
    echo "Revisa la configuración antes de continuar"
    exit 1
fi

echo ""
echo "================================================================"
echo "PASO 4: Reiniciando Nginx"
echo "================================================================"

systemctl restart nginx

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Nginx reiniciado exitosamente${NC}"
    systemctl status nginx --no-pager -l
else
    echo -e "${RED}❌ ERROR: No se pudo reiniciar Nginx${NC}"
    echo "Revisa los logs: sudo tail -f /var/log/nginx/error.log"
    exit 1
fi

echo ""
echo "================================================================"
echo "PASO 5: Verificaciones Finales"
echo "================================================================"

# Verificar puertos
echo ""
echo "Puertos en escucha:"
netstat -tulpn | grep -E ':(80|443|8443)' | grep LISTEN

# Verificar servicios
echo ""
echo "Estado de servicios:"
systemctl is-active --quiet nginx && echo -e "  Nginx:   ${GREEN}✅ Corriendo${NC}" || echo -e "  Nginx:   ${RED}❌ Detenido${NC}"
systemctl is-active --quiet hotel-backend && echo -e "  Backend: ${GREEN}✅ Corriendo${NC}" || echo -e "  Backend: ${RED}⚠️  Detenido${NC}"

# Prueba de conectividad
echo ""
echo "Pruebas de conectividad:"
HTTP_CODE=$(curl -k -s -o /dev/null -w "%{http_code}" https://localhost:443)
if [ "$HTTP_CODE" == "200" ] || [ "$HTTP_CODE" == "301" ] || [ "$HTTP_CODE" == "302" ]; then
    echo -e "  HTTPS Frontend: ${GREEN}✅ Respondiendo (código $HTTP_CODE)${NC}"
else
    echo -e "  HTTPS Frontend: ${YELLOW}⚠️  Código $HTTP_CODE${NC}"
fi

BACKEND_CODE=$(curl -k -s -o /dev/null -w "%{http_code}" https://localhost:8443)
if [ "$BACKEND_CODE" == "200" ] || [ "$BACKEND_CODE" == "401" ] || [ "$BACKEND_CODE" == "403" ]; then
    echo -e "  HTTPS Backend:  ${GREEN}✅ Respondiendo (código $BACKEND_CODE)${NC}"
else
    echo -e "  HTTPS Backend:  ${YELLOW}⚠️  Código $BACKEND_CODE${NC}"
fi

echo ""
echo "================================================================"
echo -e "${GREEN}   ✅ INSTALACIÓN HTTPS COMPLETADA${NC}"
echo "================================================================"
echo ""
echo "Tu aplicación ahora funciona con HTTPS:"
echo ""
echo "  🌐 Frontend: https://52.20.123.250"
echo "  🔌 Backend:  https://52.20.123.250:8443"
echo ""
echo "IMPORTANTE:"
echo "  1. ⚠️  Los navegadores mostrarán advertencia de seguridad"
echo "     (es normal para certificados auto-firmados)"
echo ""
echo "  2. ✅ El tráfico HTTP se redirige automáticamente a HTTPS"
echo ""
echo "  3. 🔒 Tu aplicación está completamente encriptada"
echo ""
echo "Siguiente paso:"
echo "  - Verifica que el backend tenga CORS actualizado"
echo "  - Reconstruye y reinicia el backend si hiciste cambios"
echo "  - Abre https://52.20.123.250 en tu navegador"
echo ""
echo "Para verificar el estado completo:"
echo "  bash verify-https-setup.sh"
echo ""
echo "Logs útiles:"
echo "  - Nginx:   tail -f /var/log/nginx/error.log"
echo "  - Backend: journalctl -u hotel-backend -f"
echo ""
