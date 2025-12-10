#!/bin/bash

# Script para generar certificados SSL auto-firmados para Nginx
# Este script debe ejecutarse en el servidor EC2

echo "=================================================="
echo "Generador de Certificados SSL para Nginx (HTTPS)"
echo "=================================================="
echo ""

# Verificar si se ejecuta como root
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Este script debe ejecutarse como root o con sudo"
    echo "Usa: sudo bash generate-nginx-ssl-cert.sh"
    exit 1
fi

# Crear directorio para certificados SSL
SSL_DIR="/etc/nginx/ssl"
echo "1. Creando directorio para certificados SSL: $SSL_DIR"
mkdir -p $SSL_DIR

# Generar certificado SSL auto-firmado
CERT_FILE="$SSL_DIR/nginx-selfsigned.crt"
KEY_FILE="$SSL_DIR/nginx-selfsigned.key"

echo ""
echo "2. Generando certificado SSL auto-firmado..."
echo "   Certificado: $CERT_FILE"
echo "   Llave privada: $KEY_FILE"
echo ""

# Generar certificado válido por 365 días
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout $KEY_FILE \
    -out $CERT_FILE \
    -subj "/C=MX/ST=Morelos/L=Cuernavaca/O=Hotel Paradise/OU=IT Department/CN=52.20.123.250"

# Verificar que los archivos se generaron correctamente
if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
    echo ""
    echo "✅ Certificados SSL generados exitosamente!"
    echo ""
    echo "Archivos creados:"
    ls -lh $CERT_FILE
    ls -lh $KEY_FILE
    echo ""

    # Establecer permisos correctos
    echo "3. Configurando permisos de seguridad..."
    chmod 600 $KEY_FILE
    chmod 644 $CERT_FILE

    echo ""
    echo "4. Información del certificado:"
    openssl x509 -in $CERT_FILE -text -noout | grep -E "Subject:|Issuer:|Not Before|Not After"

    echo ""
    echo "=================================================="
    echo "✅ CERTIFICADOS SSL LISTOS"
    echo "=================================================="
    echo ""
    echo "Siguiente paso:"
    echo "  1. Copia la configuración de nginx:"
    echo "     sudo cp nginx/conf.d/hotel-frontend-https.conf /etc/nginx/conf.d/"
    echo ""
    echo "  2. Verifica la configuración de nginx:"
    echo "     sudo nginx -t"
    echo ""
    echo "  3. Reinicia nginx:"
    echo "     sudo systemctl restart nginx"
    echo ""
    echo "NOTA: Los navegadores mostrarán una advertencia porque"
    echo "      es un certificado auto-firmado. Esto es normal."
    echo "      Para producción real, usa Let's Encrypt."
    echo ""
else
    echo ""
    echo "❌ ERROR: No se pudieron generar los certificados"
    exit 1
fi
