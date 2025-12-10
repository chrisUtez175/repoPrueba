#!/bin/bash

# Script de Verificación HTTPS para Hotel Paradise
# Ejecutar en el servidor EC2 después de configurar HTTPS

echo "=================================================="
echo "   Verificación de Configuración HTTPS"
echo "   Hotel Paradise Management System"
echo "=================================================="
echo ""

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Contadores
PASS=0
FAIL=0

# Función para verificar
check() {
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ PASS${NC}: $1"
        ((PASS++))
    else
        echo -e "${RED}✗ FAIL${NC}: $1"
        ((FAIL++))
    fi
}

echo "1. Verificando Certificados SSL de Nginx..."
echo "   --------------------------------------------"
if [ -f "/etc/nginx/ssl/nginx-selfsigned.crt" ] && [ -f "/etc/nginx/ssl/nginx-selfsigned.key" ]; then
    check "Certificados SSL existen"
    openssl x509 -in /etc/nginx/ssl/nginx-selfsigned.crt -noout -dates 2>/dev/null
    check "Certificado es válido"
else
    echo -e "${RED}✗ FAIL${NC}: Certificados SSL no encontrados"
    ((FAIL++))
fi

echo ""
echo "2. Verificando Configuración de Nginx..."
echo "   --------------------------------------------"
sudo nginx -t > /dev/null 2>&1
check "Sintaxis de configuración Nginx"

if [ -f "/etc/nginx/conf.d/hotel-frontend-https.conf" ]; then
    check "Archivo de configuración HTTPS existe"
else
    echo -e "${RED}✗ FAIL${NC}: Archivo hotel-frontend-https.conf no encontrado"
    ((FAIL++))
fi

echo ""
echo "3. Verificando Estado de Servicios..."
echo "   --------------------------------------------"
systemctl is-active --quiet nginx
check "Nginx está corriendo"

systemctl is-active --quiet hotel-backend
check "Backend está corriendo"

echo ""
echo "4. Verificando Puertos Abiertos..."
echo "   --------------------------------------------"
sudo netstat -tulpn | grep -q ':80 '
check "Puerto 80 (HTTP) abierto"

sudo netstat -tulpn | grep -q ':443 '
check "Puerto 443 (HTTPS) abierto"

sudo netstat -tulpn | grep -q ':8443 '
check "Puerto 8443 (Backend HTTPS) abierto"

echo ""
echo "5. Verificando Conectividad HTTPS..."
echo "   --------------------------------------------"

# Verificar nginx HTTPS
curl -k -s -o /dev/null -w "%{http_code}" https://localhost:443 | grep -q "200\|301\|302"
check "Nginx HTTPS responde"

# Verificar backend HTTPS
curl -k -s -o /dev/null -w "%{http_code}" https://localhost:8443 | grep -q "200\|401\|403"
check "Backend HTTPS responde"

# Verificar redirección HTTP -> HTTPS
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:80)
if [ "$HTTP_CODE" == "301" ] || [ "$HTTP_CODE" == "302" ]; then
    check "Redirección HTTP a HTTPS funciona"
else
    echo -e "${RED}✗ FAIL${NC}: HTTP no redirige a HTTPS (código: $HTTP_CODE)"
    ((FAIL++))
fi

echo ""
echo "6. Verificando Archivos del Frontend..."
echo "   --------------------------------------------"
if [ -d "/var/www/hotel-frontend" ]; then
    check "Directorio frontend existe"

    if [ -f "/var/www/hotel-frontend/index.html" ]; then
        check "index.html existe"
    else
        echo -e "${RED}✗ FAIL${NC}: index.html no encontrado"
        ((FAIL++))
    fi
else
    echo -e "${RED}✗ FAIL${NC}: Directorio /var/www/hotel-frontend no encontrado"
    ((FAIL++))
fi

echo ""
echo "7. Verificando Backend Application..."
echo "   --------------------------------------------"
if [ -f "/opt/hotel-backend/app.jar" ]; then
    check "Backend JAR existe"
else
    echo -e "${RED}✗ FAIL${NC}: Backend JAR no encontrado"
    ((FAIL++))
fi

# Verificar logs recientes del backend
if sudo journalctl -u hotel-backend --since "5 minutes ago" | grep -q "Started BackendApplication"; then
    check "Backend iniciado correctamente"
else
    echo -e "${YELLOW}⚠ WARNING${NC}: No se encontró mensaje de inicio reciente del backend"
fi

echo ""
echo "8. Verificando Logs de Errores..."
echo "   --------------------------------------------"

# Verificar errores recientes en nginx
NGINX_ERRORS=$(sudo tail -n 50 /var/log/nginx/error.log 2>/dev/null | grep -i "error" | wc -l)
if [ "$NGINX_ERRORS" -eq 0 ]; then
    check "No hay errores recientes en Nginx"
else
    echo -e "${YELLOW}⚠ WARNING${NC}: $NGINX_ERRORS errores encontrados en logs de Nginx"
fi

echo ""
echo "=================================================="
echo "   RESUMEN DE VERIFICACIÓN"
echo "=================================================="
echo ""
echo -e "Pruebas pasadas: ${GREEN}$PASS${NC}"
echo -e "Pruebas fallidas: ${RED}$FAIL${NC}"
echo ""

if [ $FAIL -eq 0 ]; then
    echo -e "${GREEN}=================================================="
    echo "   ✅ HTTPS CONFIGURADO CORRECTAMENTE"
    echo "==================================================${NC}"
    echo ""
    echo "Tu aplicación está lista:"
    echo "  Frontend: https://52.20.123.250"
    echo "  Backend:  https://52.20.123.250:8443"
    echo ""
else
    echo -e "${RED}=================================================="
    echo "   ⚠️  SE ENCONTRARON PROBLEMAS"
    echo "==================================================${NC}"
    echo ""
    echo "Revisa la guía GUIA_IMPLEMENTACION_HTTPS.md"
    echo "Sección: Solución de Problemas"
    echo ""
fi

echo ""
echo "Comandos útiles:"
echo "  - Ver logs de Nginx:   sudo tail -f /var/log/nginx/error.log"
echo "  - Ver logs de Backend: sudo journalctl -u hotel-backend -f"
echo "  - Reiniciar Nginx:     sudo systemctl restart nginx"
echo "  - Reiniciar Backend:   sudo systemctl restart hotel-backend"
echo ""
