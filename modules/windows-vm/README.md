# Windows VM en Linux con QEMU

Configuración para correr Windows 11 directamente con QEMU sobre Linux, usando KVM para aceleración por hardware, SPICE para el display y Samba para carpetas compartidas.

## Cómo funciona

```
Host Linux
 ├── QEMU/KVM  →  VM de Windows 11
 ├── smbd      →  comparte /home/kv/Windows con la VM
 └── SPICE     →  acceso al display vía remote-viewer
```

El disco de Windows (`data.img`) fue creado inicialmente con `dockurr/windows` vía Docker. Una vez instalado, QEMU lo corre directamente sin necesidad de Docker.

---

## Instalación automática

```bash
git clone https://github.com/k4ento/windows-vm
cd windows-vm
./install.sh
```

El script instala las dependencias, copia los scripts a `~/.config/windows/`, configura los permisos necesarios y añade la entrada en el lanzador de aplicaciones.

---

## Instalación inicial de Windows

La primera vez hay que instalar Windows en el disco. Para eso se usa Docker con la imagen `dockurr/windows`:

```bash
docker compose up
```

Accede desde el navegador en `http://localhost:8006` y sigue el instalador de Windows. Una vez terminado, detén el contenedor:

```bash
docker compose down
```

A partir de aquí ya no se necesita Docker.

---

## Configuración del sistema (una sola vez)

### Permiso para smbd en puertos bajos

QEMU levanta un servidor Samba para compartir carpetas, pero smbd necesita bindear al puerto 445 (privilegiado). Hay que darle la capability correspondiente:

```bash
sudo setcap cap_net_bind_service=+ep /usr/bin/smbd
sudo chmod 777 /var/log/samba
```

---

## Uso diario

### Iniciar la VM

```bash
~/.config/windows/start-qemu.sh
```

El script muestra el estado de inicialización en dos fases:

1. **SPICE listo** — QEMU arrancó, puedes conectarte para ver el boot
2. **Windows listo** — RDP disponible, Windows cargó completamente

### Abrir la pantalla

```bash
~/.config/windows/launch.sh
```

Inicia la VM si no está corriendo y abre `remote-viewer` con la conexión SPICE.

---

## Conexión

| Método | Dirección |
|--------|-----------|
| SPICE (display completo) | `remote-viewer spice://localhost:5930` |
| RDP | `localhost:3389` |

---

## Carpeta compartida

La carpeta `/home/kv/Windows` del host se comparte automáticamente con la VM.

Desde Windows, abre el Explorador de archivos y escribe en la barra de direcciones:

```
\\10.0.2.4\qemu
```

---

## Resolución de pantalla

La resolución está limitada a 1280×800 hasta instalar los drivers QXL y el agente SPICE dentro de Windows.

Desde el navegador dentro de Windows, descarga e instala:

```
https://www.spice-space.org/download/windows/spice-guest-tools/spice-guest-tools-latest.exe
```

Después del reinicio podrás cambiar la resolución desde Configuración de pantalla, y se ajustará automáticamente al tamaño de la ventana de `remote-viewer`.

---

## Integración con el lanzador (omarchyOS)

La VM aparece en Walker como cualquier otra aplicación. La entrada está en:

```
~/.local/share/applications/windows-qemu.desktop
```

```ini
[Desktop Entry]
Name=Windows
Comment=Start Windows VM with QEMU/SPICE
Exec=uwsm app -- ~/.config/windows/launch.sh
Icon=/home/kv/.local/share/applications/icons/windows.png
Terminal=false
Type=Application
Categories=System;Virtualization;
```

Al buscar "Windows" en Walker, lanza `launch.sh`, que inicia la VM si no está corriendo y abre `remote-viewer` automáticamente.

---

## Scripts

| Script | Descripción |
|--------|-------------|
| `install.sh` | Instalador automático — dependencias, permisos y lanzador |
| `start-qemu.sh` | Inicia QEMU con KVM, SPICE, red y carpeta compartida |
| `launch.sh` | Inicia la VM si no está corriendo y abre remote-viewer |
| `docker-compose.yml` | Solo para la instalación inicial de Windows |

---

## Recursos del sistema

La VM está configurada con:

- **RAM:** 10 GB
- **CPU:** 4 núcleos (cores 4-7 del host)
- **Disco:** 128 GB (`/home/kv/.windows/data.img`)
- **GPU:** QXL VGA con 32 MB de VRAM
