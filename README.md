# Huellero YZ — Descargador público para firma local

Versión del descargador: **1.1.0**. Este repositorio público contiene únicamente el script de recuperación y esta documentación. El código fuente y las Releases permanecen en el repositorio privado `m4570r2/huellero-yz-cliente`.

## Descargar el paquete sin firma

Revise el contenido de `instalar.ps1` antes de ejecutarlo. En Windows PowerShell 5.1 o posterior:

```powershell
irm https://raw.githubusercontent.com/m4570r2/huellero-yz-cliente-instalador/main/instalar.ps1 | iex
```

El script utiliza la sesión de GitHub CLI del usuario autorizado. Si falta GitHub CLI, ofrece instalarlo con WinGet. Si no hay una sesión válida, solicita autenticación mediante GitHub CLI. No incorpora credenciales y no altera las variables de entorno persistentes. Pulse Enter para la última Release estable o escriba un tag como `v07.14.0.9.15-r26`.

La Release privada debe adjuntar los archivos `Huellero_YZ_HOSTING_SETUP.zip` y `SHA256.txt` (64 dígitos hexadecimales). El script comprueba repositorio privado, Release estable, nombres, tamaños, SHA256 y correspondencia del manifiesto con el tag. Rechaza un manifiesto que ya contenga `firma_r14`. El firmador realiza las validaciones criptográficas y de compatibilidad completas por separado.

## Carpeta de salida

Ejemplo para R26:

```text
%USERPROFILE%\HuelleroYZ_Respaldos_GitHub\v07.14.0.9.15-r26\firma_Huellero_YZ_HOSTING_SETUP\
    Huellero_YZ_HOSTING_SETUP.zip
    SHA256.txt
```

La carpeta se llama `firma_` seguido del nombre del ZIP sin extensión. El tag distingue versiones. Solo se publica la carpeta local completa después de validar la descarga. No sobrescribe carpetas anteriores; si ya existe, conserve o mueva el respaldo antes de repetir. Abre la carpeta automáticamente.

## Firmar y publicar en hosting

1. Abra Firmador Huellero YZ. Pulse **Seleccionar ZIP** y elija `Huellero_YZ_HOSTING_SETUP.zip` dentro de la carpeta recién abierta. El firmador copia el ZIP a su ENTRADA; no necesita copiar SHA256.txt ni descomprimir el ZIP.
2. Compruebe que ENTRADA tenga un solo ZIP y que BASES contenga la versión anterior compatible. Si ya firmó esta versión, el firmador bloquea repetirla; no elimine bases para saltar esa protección.
3. Pulse **Revisar paquete y compatibilidad**. Compare versión, hash y huella pública. Escriba FIRMAR, ingrese su contraseña local dos veces y pulse **Firmar actualización**.
4. Abra HOSTING en el firmador y publique sus resultados en la ruta habitual del hosting. Suba el manifiesto `version.json` al final, después de los archivos que referencia. CLIENTE contiene el PEM público; no se publica la clave privada.

## Operación de terminales

La instalación oficial y las actualizaciones siguen en el hosting Carnes Díaz. Este descargador no instala el cliente, no ejecuta el ZIP, no firma, no sube archivos ni modifica terminales. Para instalar el cliente desde el hosting, use el procedimiento oficial existente:

```powershell
irm https://huellero.carnesdiaz.cl/setup/instalar.ps1 | iex
```

SHA256 comprueba integridad respecto de la Release; no autentica por sí solo el origen criptográfico del paquete. Mantenga el repositorio privado y controle los permisos de publicación. Nunca suba claves privadas ni contraseñas a GitHub.
