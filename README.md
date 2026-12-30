# Zentella

Navegador para Windows 10 y 11, pensado para jugar. Interfaz propia, bloqueo de anuncios y Modo Juego, con el motor Microsoft Edge WebView2.

![Página de inicio de Zentella](capturas/inicio.png)

## Descargar

**[Descargar el instalador de Zentella 0.2.4](https://github.com/suazindev/zentella/raw/main/Zentella-Instalador.exe)** (3,4 MB). También está [dentro de un zip](https://github.com/suazindev/zentella/raw/main/Zentella-Instalador.zip).

1. Abre `Zentella-Instalador.exe`.
2. El programa no está firmado, así que Windows puede avisar de que no reconoce al editor. Para seguir, pulsa **Más información > Ejecutar de todas formas**.
3. Pulsa **Instalar**. No pide permisos de administrador.

Desde la 0.2.4, Zentella avisa cuando hay una versión nueva: pulsa **Actualizar** y vuelve con tus pestañas. También puedes abrir el instalador nuevo. En ambos casos conserva favoritos y ajustes. Para quitarla, ve a las aplicaciones instaladas en los ajustes de Windows.

Para comprobar la descarga, compara su huella SHA-256 con la de [SHA256SUMS.txt](SHA256SUMS.txt):

```powershell
Get-FileHash .\Zentella-Instalador.exe
```

![Instalador de Zentella](capturas/instalador.png)

## Si no abre o falla

1. Vuelve a abrirla. Si el arranque anterior no llegó a dibujar nada, entra sola en modo seguro, sin aceleración gráfica.
2. Para forzarlo: `Zentella.exe --seguro`.
3. Manda `%LOCALAPPDATA%\Zentella\2\errores.log`, o usa **Ajustes > Zentella > Copiar informe de diagnóstico**.

En el Administrador de tareas de Windows, las páginas aparecen como «WebView2»: es el nombre que Microsoft da a su motor. `Mayús+Esc` muestra en Zentella cuánto gasta cada parte.

## Qué hace

- Pestañas arriba: arrastrar, fijar, agrupar, silenciar, vista previa y pestañas privadas.
- Bloqueo de anuncios y rastreadores con las listas EasyList y EasyPrivacy, y botón para desactivarlo por sitio.
- Modo Juego: al detectar un juego duerme las pestañas de fondo, menos las que suenan. También se activa a mano.
- Vídeo en ventana flotante con transparencia, incluso sobre un juego en ventana sin bordes. `Ctrl+Alt+G` deja pasar los clics al juego.
- Pestañas de fondo que se duermen y luego se descargan solas; panel de rendimiento.
- Ahorro de memoria: el motor web solo está en marcha mientras hay páginas abiertas. También limpia la memoria de las que usas cuando no tocas nada. Se cambia en **Ajustes > Pestañas**.
- Ocho temas con fondos dibujados por el propio programa, o tu imagen.
- Favoritos (con importación), historial, descargas, zoom por sitio, pantalla completa y recuperación de pestañas tras un cierre brusco.

No envía datos propios, no muestra noticias ni anuncios, y no incluye IA. Por su cuenta solo se conecta a `easylist.to`, para las listas del bloqueador, y a GitHub una vez al día, para saber si hay versión nueva. No envía ningún dato tuyo, y lo segundo se apaga en **Ajustes > Zentella**. El motor es de Microsoft y tiene sus propias conexiones.

## Atajos

| Acción | Tecla |
|---|---|
| Pestaña nueva, privada, cerrar, reabrir | `Ctrl+T`, `Ctrl+Mayús+N`, `Ctrl+W`, `Ctrl+Mayús+T` |
| Cambiar de pestaña | `Ctrl+Tab`, `Ctrl+1` a `Ctrl+9` |
| Barra de direcciones | `Ctrl+L` |
| Favorito, favoritos, historial, descargas | `Ctrl+D`, `Ctrl+Mayús+B`, `Ctrl+H`, `Ctrl+J` |
| Modo Juego | `Ctrl+Mayús+G` |
| Vídeo flotante | `Ctrl+Mayús+Y` |
| Silenciar la pestaña | `Ctrl+Mayús+M` |
| Rendimiento, ajustes | `Mayús+Esc`, `Ctrl+,` |
| Zoom, pantalla completa | `Ctrl` y `+`, `-` o `0`; `F11` |

## Límites

- **Google** bloquea por norma sus botones «Iniciar sesión con Google» en navegadores incrustados. Puede funcionar o no, y no depende de Zentella.
- No admite extensiones.
- Los anuncios dentro de los vídeos de YouTube y Twitch no se quitan de forma fiable.
- El vídeo flotante depende de que la web permita ampliar el vídeo.

## Medir frente a Edge y Brave

`medir.ps1` abre las mismas pestañas en cada navegador, con perfiles temporales, y compara apertura y memoria:

```powershell
powershell -ExecutionPolicy Bypass -File medir.ps1 -Zentella "$env:LOCALAPPDATA\Programs\Zentella\Zentella.exe"
```

Tarda unos 15 minutos. No hay ninguna cifra publicada: hasta medirlo en tu equipo, no se afirma que gaste menos.

## Créditos

Diseñado y creado por SuazinDEV. El código fuente no es público.

Varias ideas se inspiran en [RIFT](https://github.com/ordasin/rift), de licencia MIT. Los componentes de terceros y sus licencias están en [AVISOS-TERCEROS.txt](AVISOS-TERCEROS.txt).
