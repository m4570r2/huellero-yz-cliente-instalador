# Huellero YZ — Instalador público y recuperación

Este repositorio contiene exclusivamente el asistente público. La operación y las actualizaciones de las terminales siguen en el hosting Carnes Díaz.

## Uso

Revise instalar.ps1 antes de ejecutarlo. En PowerShell de Windows, sin elevar:

```powershell
irm https://raw.githubusercontent.com/m4570r2/huellero-yz-cliente-instalador/main/instalar.ps1 | iex
```

1. Instalación, actualización o reparación: ejecuta el instalador oficial del hosting.
2. Recuperación de respaldo: autentica con GitHub CLI, descarga la Release estable privada seleccionada de m4570r2/huellero-yz-cliente y comprueba tamaño y SHA256. Guarda los dos archivos en HuelleroYZ_Respaldos_GitHub dentro del perfil Windows. No ejecuta ni instala el ZIP recuperado.
0. Salir.

La Release privada contiene Huellero_YZ_HOSTING_SETUP.zip y SHA256.txt. El paquete está sin firma Ed25519 para revisión y firma independiente con el firmador autorizado. SHA256 verifica integridad, no sustituye la firma. Si el hosting no está disponible, se puede recuperar el respaldo pero no ejecutar la instalación oficial. Nunca publique credenciales ni claves. No es necesario instalar GitHub CLI en las terminales para la operación normal.
