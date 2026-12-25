# Guía de Boreal

[English](guide.md) | [Deutsch](guide-de.md) | **Español** | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Empezar a monitorizar

1. Descarga el DMG y su archivo SHA-256 desde la [última versión](https://github.com/NeverStock/Boreal/releases/latest). [Verifica la imagen](../SECURITY.md) antes de abrirla. Esta compilación experimental carece de firma Developer ID y notarización de Apple. Mantén Gatekeeper activo. Detente si no confías en el origen, la suma difiere o macOS avisa de malware o daños.

   Para Boreal 2.30, guarda ambos archivos en Descargas. Ejecuta este comando en Terminal y comprueba que aparezca `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. En macOS 13 o posterior, abre el DMG y haz doble clic en **Boreal Installer**. El instalador usa el idioma del sistema. Pulsa el globo para cambiarlo. Elige **Monitorización** → **Instalar Boreal** → **Abrir Boreal**. Boreal se instala en `~/Applications` sin permisos de administrador. macOS controla los ventiladores. Cierra el instalador y expulsa la imagen.

Pulsa el icono de la barra de menús. La gráfica muestra las temperaturas de CPU y GPU del último minuto. En los Mac compatibles con chip de Apple, **Potencia SoC** estima la potencia instantánea del chip en vatios. No mide el consumo total ni la descarga de la batería.

**0 RPM** indica que el ventilador está parado. Un guion indica que falta la lectura. En los Mac sin ventiladores se oculta esta sección. Consulta los [sensores disponibles](../COMPATIBILITY.md#reading-the-display).

## Personalizar la barra de menús

Pulsa el engranaje o **⌘,** para abrir **Ajustes**. En **Idioma**, elige **Sistema** u otro idioma. En **Barra de menús** tienes tres opciones.

- **Icono y datos** — Muestra el icono y los valores actuales. Puedes ocultar la potencia del chip por separado.
- **Solo icono** — Deja el icono sin cifras.
- **Ocultar todo** — Quita el elemento. Abre de nuevo Boreal desde Aplicaciones para recuperar la ventana.

El icono sigue al ventilador más rápido, incluso si los controla macOS. Se detiene si no hay velocidades positivas. La animación se pausa si el icono está oculto, la pantalla está en reposo o está activado Reducir movimiento. Si Boreal no confirma la devolución del control a macOS, el aviso tiene prioridad.

Al cerrar la última ventana termina el proceso de la interfaz. La monitorización continúa. Pulsa **⌘Q** para salir.

## ¿Se reduce el rendimiento por el calor?

Pulsa **Limitación térmica** bajo la gráfica para ver el estado térmico de macOS y los límites disponibles de velocidad y tiempo de CPU y de rendimiento térmico de la GPU.

| Estado | Significado |
| --- | --- |
| **No detectada** | Sin indicios actuales. Pueden pasar inadvertidas caídas breves o limitaciones de un núcleo. |
| **Midiendo…** | Boreal establece un nivel de referencia. |
| **Activa** | macOS informa de una presión térmica grave o crítica que afecta al rendimiento. |
| **Activa (GPU)** | El controlador térmico de la GPU informa de un límite de rendimiento. |
| **Caída del rendimiento** | El mismo grupo de núcleos trabaja repetidamente a niveles de rendimiento inferiores bajo carga alta. |
| **Probable (CPU)** | La caída coincide con mayor presión térmica o persiste con la CPU caliente. Es una estimación. |
| **Límite de CPU confirmado** | macOS limita la velocidad o el tiempo de CPU por debajo del 100 %. La gestión de energía también puede causarlo. |
| **Sin datos** | La lectura no está disponible. |

En `Mac17,9`, **CPU bajo carga** es experimental. Comprueba el estado cada 4 segundos con carga y cada 2 con mucho calor. Se pausa con poca carga. Verde indica ausencia de indicios, amarillo una ralentización, naranja una probable limitación y rojo un límite confirmado. En el resumen tienen prioridad la presión térmica y los límites de GPU. **Señal de límite CPU** por sí solo no demuestra una caída.

Con un perfil de ventilación verificado y el Mac frío, la gráfica puede mostrar dos muestras juntas cada 2 segundos. Se conservan ambas. El control y el diagnóstico siguen en cada ciclo. Los aumentos de carga, avisos y cambios de modo se ven de inmediato. La monitorización sin control mantiene su ritmo habitual.

La comprobación adicional de CPU solo funciona con la ventana visible. La temperatura por sí sola no activa el indicador. Consulta las [señales](../COMPATIBILITY.md#throttling-signals).

## Control experimental de los ventiladores

**Monitorización y control de ventiladores** solo está disponible en el MacBook Pro con M5 Pro identificado como `Mac17,9` en modo arm64 nativo. Requiere instalación aparte y permisos de administrador. Lee primero la [guía de configuración y recuperación](../CONTROL.md). Para el uso normal y los informes de compatibilidad, elige **Monitorización**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/es-dark.png">
    <img src="../images/guides/es-light.png" width="480" alt="Panel simulado con umbral de 85 °C, inicio anticipado y devolución del control a macOS a 77 °C">
  </picture>
</p>

Activa **Refrigeración automática** y elige 75, 80 u 85 °C en **Umbral principal**. Si el retorno automático está activo, macOS recupera el control tras 10 segundos a la temperatura de retorno o por debajo de ella. Si la carga vuelve a subir, la comprobación puede durar hasta 3 segundos más. Sin retorno automático, el enfriamiento por sí solo no devuelve el control. Para devolverlo manualmente, desactiva **Refrigeración automática** y comprueba que macOS haya tomado el control.

El interruptor **Volver a macOS** activa o desactiva la devolución automática. Pulsa la temperatura e introduce un entero. Pulsa **Return** o cambia de campo para guardar. **Esc** cancela. Una entrada no válida restaura el valor anterior. Con un umbral de 85 °C puedes elegir 55–84 °C en pasos de 1 °C. Al cambiar el umbral se conserva la diferencia.

La [curva](../images/guides/es-curve.png) usa la mayor temperatura entre CPU y GPU. Con umbral de 85 °C y retorno a 77 °C, el modo **Anticipada** puede empezar a enfriar a 78 °C si el chip consume al menos 35 W durante 3 segundos.

La curva regula los ventiladores. Los límites térmicos de fábrica se mantienen. La temperatura máxima depende de la carga y la capacidad de refrigeración. Compara temperaturas, rendimiento y RPM en la [prueba de tres minutos del M5 Pro](benchmark.md).

## Buscar actualizaciones

Desde la versión 2.30, Boreal busca versiones estables en GitHub a diario mientras se ejecuta. Desactiva **Buscar actualizaciones a diario** en los ajustes si lo prefieres. Elige **Buscar actualizaciones…** allí o con un clic derecho en el icono. Con la versión 2.29 o anterior, [descarga el instalador](https://github.com/NeverStock/Boreal/releases/latest) manualmente una vez.

1. Revisa las versiones, el tamaño y las notas en el idioma de la publicación de GitHub. Elige **Más tarde** para aplazar o **Ver en GitHub** para ver los detalles.
2. Pulsa **Descargar**. Boreal compara el tamaño y el SHA-256 del DMG con GitHub. Así verifica la integridad, pero no la identidad del editor. Lee las [notas de seguridad](../SECURITY.md#release-checks).
3. Si confías en el archivo, pulsa **Abrir instalador**. Boreal vuelve a verificar la imagen y pide a macOS que abra el instalador. Mantén Gatekeeper activo y detente ante avisos de malware o daños.
4. Si controlas los ventiladores, sigue antes los [pasos para instalaciones protegidas](../CONTROL.md#set-up-from-the-disk-image) y confirma que macOS ha recuperado el control. Sal con **⌘Q** y elige **Actualizar Boreal**. Los archivos protegidos requieren autorización de administrador. Vuelve a abrir Boreal, cierra el instalador y expulsa la imagen.

## Actualizar o eliminar Boreal

Conserva un DMG de confianza. Estos pasos corresponden a **Monitorización** en `~/Applications`. Para instalaciones protegidas, consulta la [guía de recuperación](../CONTROL.md).

- Sal de Boreal, [verifica el nuevo DMG](../SECURITY.md), abre **Boreal Installer** y elige **Actualizar Boreal**. La copia anterior se guarda en `~/Applications/.Boreal.previous`. Muévela antes de otra actualización.
- Sal de Boreal y elige **Acciones** → **Deshacer la actualización** en el instalador. La versión actual pasa a ser la copia de seguridad.
- Desactiva **Abrir al iniciar sesión**, sal de Boreal y elige **Acciones** → **Eliminar Boreal…**. Se conservan los ajustes y las copias.

## Informar sobre la compatibilidad

Abre [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Son especialmente útiles los informes de Mac sin ventiladores o con Intel. Sigue la [guía](../COMPATIBILITY.md#share-a-result) y omite números de serie, nombres de usuario y datos personales.

[Volver a Boreal](../README.md) | [Notas de la versión](../CHANGELOG.md) | [Informar de una vulnerabilidad](../SECURITY.md#reporting)
