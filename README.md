
<p align="center">
  <img src="./assets/branding/icon.png" alt="NoWater Logo" width="160">
</p>

<h1 align="center">NoWater</h1>

<p align="center">
  Descarga videos de TikTok sin marca de agua.
  <br>
  Gratis, sin publicidad y sin registro.
</p>


<p align="center">
  <a href="https://github.com/Diego-Dev123/noWater/releases/download/NoWaterv1/NoWater.apk">
    <strong>Descargar para Android (.apk)</strong>
  </a>
  &nbsp;|&nbsp;
  <a href="https://github.com/Diego-Dev123/noWater/releases/download/NoWaterv1IOs/NoWater.ipa">
    <strong>Descargar para iOS (.ipa)</strong>
  </a>
</p>


<p align="center">
  <a href="https://github.com/Diego-Dev123/noWater/releases">
    Ver todas las versiones
  </a>
</p>

<p align="center">
  <sub>Android: instalación directa. iOS: requiere firma e instalación mediante Sideloadly o equivalente.</sub>
</p>

---



---

## Acerca del proyecto

NoWater es una aplicación móvil desarrollada con Flutter y Dart que permite descargar videos de TikTok sin marca de agua y guardarlos directamente en la galería del dispositivo.

El proyecto está enfocado en ofrecer una experiencia sencilla, rápida y libre de publicidad, sin necesidad de crear una cuenta.

## Características

- Descarga de videos sin marca de agua.
- Calidad HD cuando está disponible.
- Compatibilidad con enlaces directos y acortados de TikTok.
- Extracción automática de enlaces desde texto compartido.
- Progreso de descarga en tiempo real.
- Cancelación de descargas.
- Guardado directo en la galería.
- Vista previa y reproducción de videos.
- Opción para compartir archivos descargados.
- Gestión de errores y reintentos automáticos.
- Sin publicidad, registro ni suscripciones.

## Instalación

### Android

1. Descarga el archivo `NoWater.apk` desde [GitHub Releases](https://github.com/Diego-Dev123/noWater/releases/latest).
2. Abre el archivo descargado.
3. Autoriza la instalación desde fuentes externas si Android lo solicita.
4. Instala y abre la aplicación.

Actualmente, la distribución está disponible mediante APK para Android.

## Uso

1. Abre TikTok y copia el enlace de un video.
2. Abre NoWater y pega el enlace.
3. Pulsa el botón de descarga.
4. Espera a que finalice el proceso.
5. Reproduce, comparte o consulta el video desde la galería.

## Tecnologías

| Tecnología | Propósito |
| :--- | :--- |
| Flutter | Desarrollo multiplataforma |
| Dart | Lenguaje de programación |
| Riverpod | Gestión de estado |
| Dio | Peticiones HTTP y descargas |
| Gal | Almacenamiento en galería |
| Video Player | Reproducción multimedia |
| Share Plus | Compartir archivos |
| TikWM | Proveedor externo de videos |

## Arquitectura

El proyecto utiliza una arquitectura por capas, separando las reglas de negocio, los servicios externos y la interfaz de usuario.

```text
lib/
├── domain/           # Entidades y reglas de negocio
├── application/      # Casos de uso y flujo de descarga
├── infrastructure/   # Servicios y acceso a recursos externos
├── presentation/     # Interfaz y gestión de estado
└── main.dart         # Punto de entrada
```

Esta organización facilita el mantenimiento, las pruebas y la sustitución del proveedor de descarga sin modificar la interfaz de usuario.

## Desarrollo local

### Requisitos

- Flutter SDK
- Dart SDK
- Android SDK
- Git
- Dispositivo Android o emulador

### Clonar el repositorio

```bash
git clone https://github.com/Diego-Dev123/noWater.git
cd noWater
```

### Instalar dependencias

```bash
flutter pub get
```

### Ejecutar la aplicación

```bash
flutter run
```

### Ejecutar pruebas

```bash
flutter test
```

### Generar APK

```bash
flutter build apk --release
```

El archivo generado estará disponible en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Privacidad

NoWater no requiere cuentas de usuario ni mantiene un historial persistente de descargas.

Los videos se almacenan localmente en el dispositivo. Las consultas necesarias para obtener los videos se realizan mediante un proveedor externo.

## Limitaciones

NoWater utiliza TikWM, un servicio externo no oficial. La disponibilidad de las descargas depende del funcionamiento de dicho proveedor.

La aplicación no está afiliada, patrocinada ni respaldada por TikTok o ByteDance.

El usuario es responsable de respetar los derechos de autor y las condiciones de uso de las plataformas. Se recomienda descargar únicamente contenido propio o autorizado.



**Diego s**

Desarrollador de software.



---

<p align="center">
  <sub>NoWater — Simple, gratuito y sin publicidad.</sub>
</p>

