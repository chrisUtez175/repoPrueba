# 📁 Directorio Nginx - Configuración HTTPS

Este directorio contiene todos los archivos necesarios para configurar HTTPS en tu servidor EC2.

---

## 📄 Archivos Disponibles

### 1. `hotel-frontend-https.conf`
**Propósito:** Configuración de Nginx para servir el frontend con HTTPS

**Características:**
- ✅ Redirección automática HTTP → HTTPS
- ✅ Servidor HTTPS en puerto 443
- ✅ Headers de seguridad (HSTS, X-Frame-Options, etc.)
- ✅ Proxy inverso al backend HTTPS (puerto 8443)
- ✅ Cache optimizado para recursos estáticos
- ✅ Soporte para PWA (Service Worker y Manifest)

**Ubicación en servidor:**
```
/etc/nginx/conf.d/hotel-frontend-https.conf
```

**Cómo usar:**
```bash
# Copiar al servidor
sudo cp hotel-frontend-https.conf /etc/nginx/conf.d/

# Verificar configuración
sudo nginx -t

# Aplicar cambios
sudo systemctl reload nginx
```

---

### 2. `generate-nginx-ssl-cert.sh`
**Propósito:** Generar certificados SSL auto-firmados para Nginx

**Qué hace:**
- Crea directorio `/etc/nginx/ssl/`
- Genera certificado SSL válido por 365 días
- Configura permisos de seguridad correctos
- Muestra información del certificado generado

**Cómo usar:**
```bash
# Dar permisos de ejecución
chmod +x generate-nginx-ssl-cert.sh

# Ejecutar como root
sudo ./generate-nginx-ssl-cert.sh
```

**Salida esperada:**
```
Certificados generados en:
  /etc/nginx/ssl/nginx-selfsigned.crt
  /etc/nginx/ssl/nginx-selfsigned.key
```

---

### 3. `setup-https-complete.sh` ⭐ RECOMENDADO
**Propósito:** Instalación automática completa de HTTPS

**Qué hace (TODO EN UNO):**
1. ✅ Genera certificados SSL
2. ✅ Crea configuración Nginx HTTPS
3. ✅ Respalda configuración anterior
4. ✅ Verifica sintaxis de Nginx
5. ✅ Reinicia Nginx
6. ✅ Verifica que todo funcione

**Cómo usar:**
```bash
# Dar permisos
chmod +x setup-https-complete.sh

# Ejecutar
sudo ./setup-https-complete.sh
```

**⚡ Este es el script más rápido para configurar todo de una vez**

---

### 4. `verify-https-setup.sh`
**Propósito:** Verificar que la configuración HTTPS esté correcta

**Qué verifica:**
- ✅ Existencia de certificados SSL
- ✅ Validez de certificados
- ✅ Configuración de Nginx
- ✅ Estado de servicios (Nginx y Backend)
- ✅ Puertos abiertos (80, 443, 8443)
- ✅ Conectividad HTTPS
- ✅ Redirección HTTP → HTTPS
- ✅ Archivos del frontend
- ✅ Backend JAR
- ✅ Logs de errores

**Cómo usar:**
```bash
chmod +x verify-https-setup.sh
sudo ./verify-https-setup.sh
```

**Salida esperada:**
```
Pruebas pasadas: 15
Pruebas fallidas: 0
✅ HTTPS CONFIGURADO CORRECTAMENTE
```

---

## 🚀 Guía de Uso Rápido

### Opción 1: Instalación Automática (Recomendado) ⚡

```bash
# 1. Subir archivos al servidor EC2
scp -i "tu-llave.pem" nginx/*.sh ec2-user@52.20.123.250:/tmp/

# 2. Conectar por SSH
ssh -i "tu-llave.pem" ec2-user@52.20.123.250

# 3. Ejecutar instalación automática
cd /tmp
chmod +x setup-https-complete.sh
sudo ./setup-https-complete.sh

# 4. Verificar instalación
chmod +x verify-https-setup.sh
sudo ./verify-https-setup.sh
```

**Tiempo estimado:** 2-3 minutos ⚡

---

### Opción 2: Instalación Manual Paso a Paso

```bash
# Paso 1: Generar certificados SSL
chmod +x generate-nginx-ssl-cert.sh
sudo ./generate-nginx-ssl-cert.sh

# Paso 2: Copiar configuración nginx
sudo cp hotel-frontend-https.conf /etc/nginx/conf.d/

# Paso 3: Desactivar configuración HTTP anterior
sudo mv /etc/nginx/conf.d/hotel-frontend.conf \
        /etc/nginx/conf.d/hotel-frontend.conf.disabled

# Paso 4: Verificar configuración
sudo nginx -t

# Paso 5: Reiniciar nginx
sudo systemctl restart nginx

# Paso 6: Verificar todo funciona
chmod +x verify-https-setup.sh
sudo ./verify-https-setup.sh
```

**Tiempo estimado:** 5-10 minutos

---

## 📋 Pre-requisitos en AWS

Antes de ejecutar los scripts, asegúrate de:

### 1. Security Group configurado

Reglas de entrada necesarias:

| Type  | Protocol | Port | Source    | Description |
|-------|----------|------|-----------|-------------|
| HTTP  | TCP      | 80   | 0.0.0.0/0 | Redirección |
| HTTPS | TCP      | 443  | 0.0.0.0/0 | Frontend    |
| Custom| TCP      | 8443 | 0.0.0.0/0 | Backend API |
| SSH   | TCP      | 22   | Tu IP     | Administración |

### 2. Servicios corriendo en EC2

```bash
# Verificar nginx
systemctl status nginx

# Verificar backend
systemctl status hotel-backend
```

---

## 🧪 Verificación Post-Instalación

### Desde el navegador:

1. **Frontend HTTPS:**
   ```
   https://52.20.123.250
   ```
   - ⚠️ Advertencia de certificado (normal, es auto-firmado)
   - Hacer clic en "Avanzado" → "Continuar"

2. **Redirección HTTP → HTTPS:**
   ```
   http://52.20.123.250
   ```
   - Debe redirigir automáticamente a HTTPS

3. **Backend API:**
   ```
   https://52.20.123.250:8443/api/users
   ```
   - Debe responder (puede ser 401 sin autenticación)

### Desde línea de comandos:

```bash
# Probar frontend HTTPS
curl -k https://52.20.123.250

# Probar backend HTTPS
curl -k https://52.20.123.250:8443

# Verificar redirección HTTP → HTTPS
curl -I http://52.20.123.250
# Debe mostrar: HTTP/1.1 301 Moved Permanently
# Location: https://...
```

---

## 🔧 Solución de Problemas

### Error: "nginx: [emerg] cannot load certificate"

**Causa:** Certificados SSL no encontrados

**Solución:**
```bash
sudo ./generate-nginx-ssl-cert.sh
```

---

### Error: "nginx: [emerg] bind() to 0.0.0.0:443 failed"

**Causa:** Puerto 443 ya en uso o falta permisos

**Solución:**
```bash
# Ver qué está usando el puerto
sudo netstat -tulpn | grep :443

# Reiniciar nginx
sudo systemctl restart nginx
```

---

### Error CORS en navegador

**Causa:** Backend no permite origen HTTPS

**Solución:**
1. Verifica `application.properties` tenga:
   ```properties
   cors.allowed-origins=...,https://52.20.123.250,...
   ```

2. Reconstruye backend:
   ```bash
   cd backend
   mvn clean package -DskipTests
   ```

3. Reinicia backend:
   ```bash
   sudo systemctl restart hotel-backend
   ```

---

### Frontend muestra página en blanco

**Causa:** Archivos no existen o permisos incorrectos

**Solución:**
```bash
# Verificar archivos existen
ls -lh /var/www/hotel-frontend/index.html

# Corregir permisos
sudo chown -R nginx:nginx /var/www/hotel-frontend
sudo chmod -R 755 /var/www/hotel-frontend
```

---

## 📊 Estructura de Archivos en Servidor

Después de la instalación, deberías tener:

```
/etc/nginx/
├── nginx.conf
├── conf.d/
│   ├── hotel-frontend-https.conf       (activo)
│   └── hotel-frontend.conf.disabled    (respaldo)
└── ssl/
    ├── nginx-selfsigned.crt            (certificado)
    └── nginx-selfsigned.key            (llave privada)

/var/www/
└── hotel-frontend/
    ├── index.html
    ├── assets/
    ├── sw.js
    └── manifest.json

/opt/
└── hotel-backend/
    └── app.jar
```

---

## 📖 Documentación Adicional

Para más información, consulta:

- **Guía Completa:** `../GUIA_IMPLEMENTACION_HTTPS.md`
- **Resumen Ejecutivo:** `../RESUMEN_HTTPS.md`

---

## 🎓 Notas Técnicas

### Certificados Auto-firmados vs Certificados Reales

**Auto-firmados (lo que usamos):**
- ✅ Encriptación TLS/SSL completa
- ✅ Gratis e instantáneo
- ✅ Ideal para desarrollo/demostración
- ⚠️ Advertencia en navegadores (esperado)

**Certificados Reales (Let's Encrypt):**
- ✅ Sin advertencias en navegadores
- ✅ Validado por CA reconocida
- ❌ Requiere dominio propio (no funciona con solo IP)
- ❌ Requiere renovación cada 90 días

### Configuración SSL/TLS

Nuestra configuración usa:
- **Protocolos:** TLS 1.2 y TLS 1.3
- **Ciphers:** ECDHE-ECDSA/RSA con AES-GCM
- **Headers:** HSTS, X-Frame-Options, CSP
- **Duración certificado:** 365 días

---

## 📞 Comandos Útiles

```bash
# Ver logs de nginx en tiempo real
sudo tail -f /var/log/nginx/error.log
sudo tail -f /var/log/nginx/access.log

# Ver logs de backend
sudo journalctl -u hotel-backend -f

# Reiniciar servicios
sudo systemctl restart nginx
sudo systemctl restart hotel-backend

# Verificar configuración nginx
sudo nginx -t

# Recargar configuración nginx (sin downtime)
sudo systemctl reload nginx

# Ver certificado SSL
openssl x509 -in /etc/nginx/ssl/nginx-selfsigned.crt -text -noout

# Probar HTTPS localmente
curl -k -v https://localhost:443
```

---

**Estado:** ✅ Todos los archivos listos para desplegar

**Próximo paso:** Ejecutar `setup-https-complete.sh` en tu servidor EC2
