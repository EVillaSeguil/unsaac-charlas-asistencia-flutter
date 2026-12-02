# Sistema de Control de Asistencia a Charlas CC — UNSAAC (Flutter Offline-First)

Aplicación móvil multiplataforma (**Android / iOS**) desarrollada en **Flutter** para la **Escuela Profesional de Ingeniería Informática y de Sistemas — UNSAAC** (curso *Desarrollo de Software II*, Práctica Calificada 01).

Permite gestionar el ciclo de conferencias y charlas magistrales de Ciencias de la Computación con arquitectura **Clean Architecture**, gestión de estado reactiva con **Riverpod**, precarga desde **`assets/charlas_cc_unsaac.csv`**, consumo **REST/JSON con fallback resiliente**, emisión/lectura de **códigos QR dinámicos firmados (HMAC-SHA256)**, carga de **comprobantes en Foto/PDF** y persistencia local **SQLite Offline-First** con cola transaccional de sincronización.

---

## 1. Arquitectura del Proyecto (Clean Architecture)

El código fuente está organizado por funcionalidades (`features`) y separación estricta en capas **Presentation (UI)**, **Domain** y **Data**:

```text
assets/
└── charlas_cc_unsaac.csv              # Catálogo oficial de charlas CC - UNSAAC
lib/
├── main.dart                          # Punto de entrada, inicialización SQLite y ProviderScope
├── app.dart                           # Enrutamiento reactivo según sesión y rol
├── core/
│   ├── config/                        # Configuración global y tema Material 3 UNSAAC
│   ├── database/                      # Esquema SQLite (users, talks, attendances, sync_queue)
│   ├── di/                            # Inyección de dependencias con Riverpod
│   ├── errors/                        # Excepciones de Data y Failures de Domain
│   ├── network/                       # NetworkInfo, ApiClient REST/JSON y MockApiServer fallback
│   ├── services/                      # NearbyBroadcastService (emisión/detección Bluetooth/BLE)
│   ├── utils/                         # TalkCsvParser, QrTokenService (HMAC), SecurityUtils, DateFormatter
│   └── widgets/                       # OfflineSyncBanner, StatusBadge, EmptyStateView
└── features/
    ├── auth/                          # Registro/login con código universitario y roles
    │   ├── domain/                    # UserEntity, AuthRepository, AuthUseCases
    │   ├── data/                      # UserModel, AuthLocalDataSource, AuthRepositoryImpl
    │   └── presentation/              # AuthNotifier, LoginPage, RegisterStudentPage
    ├── talks/                         # Catálogo, filtros, CRUD docente, carga CSV, QR dinámico
    │   ├── domain/                    # TalkEntity, TalkFilter, TalkRepository, TalkUseCases
    │   ├── data/                      # TalkModel, TalkLocalDataSource, TalkRemoteDataSource
    │   └── presentation/              # TalksNotifier, TalkCatalogPage, TalkDetailPage, TalkFormPage, AdminQrBroadcastPage
    ├── attendance/                    # Escaneo QR, comprobantes PDF/Foto, reportes y cola Offline-First
    │   ├── domain/                    # AttendanceEntity, SyncQueueItem, AttendanceRepository, UseCases
    │   ├── data/                      # AttendanceModel, SyncQueueModel, AttendanceLocal/RemoteDataSource
    │   └── presentation/              # Student/AdminAttendanceNotifier, SyncNotifier, QrScannerPage, ProofUploadPage, StudentHistoryPage, AdminAttendanceReportPage, SyncQueuePage
    └── home/
        └── presentation/pages/        # AdminShellPage y StudentShellPage
```

---

## 2. Dependencias Principales (`pubspec.yaml`)

- **Gestión de estado e inyección**: `flutter_riverpod`
- **Persistencia local Offline-First**: `sqflite`, `path`, `path_provider`, `shared_preferences`
- **Conectividad y REST/JSON**: `connectivity_plus`, `http`
- **Parsing CSV**: `csv`
- **QR Dinámico y Escaneo**: `qr_flutter`, `mobile_scanner`, `crypto`
- **Comprobantes Foto/PDF y archivos**: `image_picker`, `file_picker`
- **Utilidades**: `intl`, `uuid`
- **Pruebas con SQLite real**: `sqflite_common_ffi` (`dev_dependencies`)

---

## 3. Funcionalidades Implementadas por Rol

### Rol Administrador / Ponente (Docente)
- **Inicio de sesión seguro** con verificación por hash SHA-256.
- **Gestión de charlas**: crear, editar y listar charlas de Ciencias de la Computación.
- **Carga masiva CSV**: precarga automática desde `assets/charlas_cc_unsaac.csv` e importación de archivos `.csv` adicionales desde el dispositivo.
- **Emisión de QR dinámico y único por charla**: token JSON/compacto firmado con HMAC-SHA256 que rota cada 30 segundos (con ventana de gracia y copia de token para pruebas en emulador).
- **Emisión Bluetooth / Proximidad (opcional)**: activación de visibilidad BLE simulada para registro rápido en auditorio.
- **Reportes y validación de comprobantes**: filtro por charla y estado, visualización previa de imágenes y metadata PDF, y aprobación/rechazo con observación.

### Rol Estudiante de Pregrado
- **Registro e inicio de sesión** con código universitario (6–8 dígitos), correo institucional, escuela profesional y semestre.
- **Catálogo de charlas filtrable** por texto, **fecha**, **área temática** y **ponente**.
- **Marcado de asistencia**:
  - **Vía QR Dinámico**: escaneo por cámara (`mobile_scanner`) o validación de token compacto.
  - **Vía Carga de Comprobante (Contingencia)**: cámara, galería o archivo PDF/imagen almacenado localmente de forma persistente.
  - **Vía Proximidad Bluetooth**: detección cuando el docente activa visibilidad.
- **Historial y progreso**: cálculo de horas académicas aprobadas, horas en revisión, barra de progreso hacia la meta del ciclo y estado de sincronización.

---

## 4. Instalación y Ejecución

### Requisitos previos
- Flutter SDK `>= 3.47.x` (Dart `>= 3.13.x`)
- Android Studio / Xcode o emulador Android/iOS configurado

### Pasos de ejecución
```bash
# 1. Instalar dependencias
flutter pub get

# 2. Verificar análisis estático
flutter analyze

# 3. Ejecutar pruebas unitarias y de widgets (incluye flujo SQLite Offline-First)
flutter test

# 4. Ejecutar en dispositivo o emulador
flutter run
```

---

## 5. Cuentas de Demostración Pre-cargadas

La pantalla de inicio de sesión incluye accesos rápidos de 1 toque:

| Rol | Identificador | Contraseña |
|---|---|---|
| **Docente / Ponente** | `docente@unsaac.edu.pe` (o `DOC001`) | `docente123` |
| **Estudiante 1** | `204512` | `123456` |
| **Estudiante 2** | `211089` | `123456` |

---

## 6. Sincronización en Vivo entre 2 Celulares (Hotspot / LAN)

Para demostrar en vivo con dos celulares (**Docente** y **Estudiante**) sincronizándose contra un servidor REST real compartido:

1. Activa el **Hotspot móvil** en el celular del Docente y conecta a ese Hotspot la **laptop** y el **celular del Estudiante**.
2. En la laptop ejecuta:
   ```bash
   dart run server/unsaac_rest_server.dart
   ```
   El servidor mostrará la URL local (ej. `http://192.168.x.x:8080/v1`) en el puerto `8080`.
3. En ambos celulares, toca el icono de servidor (**DNS**) en el Login (o en la pestaña **Offline**), ingresa la URL mostrada por la laptop y pulsa **Guardar y Probar Conexión**.
4. Todo lo que el Estudiante registre (QR o comprobante foto/PDF) se sincronizará al servidor y aparecerá al instante en la pestaña **Reportes** del Docente para su aprobación/rechazo.

---

## 7. Guía de Pruebas Offline-First (Sin señal en Paraninfo / Auditorio)

1. Inicia sesión como **Docente / Ponente**, entra a **Emitir QR**, selecciona una charla y pulsa **Copiar Token** (o proyecta el QR en pantalla).
2. En el banner superior de estado de red, activa el interruptor **Offline** (simula pérdida de señal en el Paraninfo) o desactiva el Wi-Fi/datos del teléfono.
3. Cambia a la cuenta **Estudiante (204512)**, ve a **Escanear** y escanea el QR (o pega el token copiado).
4. Verifica en **Mi Historial** y en la vista **Offline** que la asistencia quedó persistida en **SQLite** con estado **Aprobada** y badge **Pendiente Sync** dentro de `sync_queue`.
5. Prueba también subir un **Comprobante** (foto o PDF) en modo Offline: se guarda localmente en el directorio de la app y se encola para subida.
6. Desactiva el interruptor **Offline** (o recupera conexión): la app detecta la reconexión y **sincroniza automáticamente** la cola pendiente contra el servicio REST/JSON (con fallback local automático si no hay servidor externo levantado), descargando además novedades del catálogo REST (`CC-2026-API-013`).

---

## 8. Estructura para Empaquetado de Entrega

Antes de generar el archivo `Apellido1_Apellido2_Apellido3_PC_Flutter.zip`, ejecuta `flutter clean` o excluye `.dart_tool/`, `build/`, `.idea/` para mantener un comprimido liviano con:

- `lib/` (código fuente completo)
- `assets/charlas_cc_unsaac.csv`
- `test/` (pruebas unitarias y de widgets)
- `android/`, `ios/`
- `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`
- `README.md`
