# Integración de Apertura de Productos (ACE 12 + Kafka)

Solución de integración que recibe solicitudes de apertura de productos desde un canal digital, las valida, las transforma para un sistema legado, publica eventos en Kafka y deja trazabilidad completa.

**Stack:** IBM App Connect Enterprise 12 (ACE) · Apache Kafka (Docker) · REST API · ESQL

---

## 1. Qué debes tener instalado

Antes de empezar, asegúrate de tener:

| Requisito | Detalle |
|-----------|---------|
| **ACE Toolkit 12** | IBM App Connect Enterprise 12 (también conocido como BUS 12) |
| **Docker Desktop** | En ejecución, para levantar Kafka |
| **Postman** | O `curl` / PowerShell para probar la API |
| **Windows + PowerShell** | Para los scripts del proyecto |
| **Puerto 7800** | Libre — HTTP Input del Integration Node |
| **Puerto 9092** | Libre — broker Kafka |

---

## 2. Levantar Kafka y crear los tópicos

Abre una terminal en la carpeta del proyecto:

```powershell
cd <ruta-del-proyecto>\kafka-local
docker compose up -d
```

Espera unos segundos a que el contenedor `kafka-local` esté listo. Luego crea los tópicos:

**Tópico principal (obligatorio):**

```bash
docker exec -it kafka-local /opt/kafka/bin/kafka-topics.sh --create --topic product-events --bootstrap-server localhost:9092 --partitions 1 --replication-factor 1
```

**Tópico DLQ — opcional (bonus):**

```bash
docker exec -it kafka-local /opt/kafka/bin/kafka-topics.sh --create --topic product-events.dlq --bootstrap-server localhost:9092 --partitions 1 --replication-factor 1
```

**Verificar que los tópicos existen:**

```bash
docker exec kafka-local /opt/kafka/bin/kafka-topics.sh --list --bootstrap-server localhost:9092
```

> **Alternativa:** puedes crear ambos tópicos automáticamente con `.\scripts\create-topics.ps1`

---

## 3. Importar el proyecto ACE en el Toolkit

1. Abre **IBM App Connect Toolkit 12**.
2. Menú **File → Import → IBM Integration → Project Interchange**.
3. Selecciona el archivo **`myAPPBUS.zip`** en la raíz del proyecto (`kafka-local/myAPPBUS.zip`).
4. Acepta la importación.
5. En **Integration Explorer**, crea un **Integration Node** (por ejemplo `NODE1`) si no tienes uno, y haz clic derecho → **Start**.

> **Nota:** Si `myAPPBUS.zip` no está en el repositorio, expórtalo desde Toolkit antes de entregar:
> clic derecho en el proyecto → **Export → Project Interchange** → guardar como `myAPPBUS.zip` en la raíz de `kafka-local`.

El proyecto importado incluye estas **Applications**:

- `ProductIntegrationApp` — flujo principal de la API
- `LegacySimulatorApp` — simulador del sistema legado
- `ProductEventConsumerApp` — consumidor de eventos Kafka

---

## 4. Generar un BAR por aplicación y desplegarlas

Por cada **Application** del proyecto importado:

1. Clic derecho en la aplicación → **Build BAR file**.
2. Repite para las 3 aplicaciones.

Luego despliega en tu Integration Node:

1. Clic derecho en el nodo (ej. `NODE1`) → **Deploy**.
2. Selecciona las 3 aplicaciones.
3. Confirma que los message flows quedan en estado **Started**.

**Despliegue alternativo por consola** (opcional):

```powershell
# Ajusta ACE_HOME según tu instalación
& "C:\Program Files\IBM\ACE\12.0.12.27\tools\run\mqsideploy.exe" NODE1 -a ProductIntegrationApp.bar
& "C:\Program Files\IBM\ACE\12.0.12.27\tools\run\mqsideploy.exe" NODE1 -a LegacySimulatorApp.bar
& "C:\Program Files\IBM\ACE\12.0.12.27\tools\run\mqsideploy.exe" NODE1 -a ProductEventConsumerApp.bar
```

Más detalles en [`scripts/deploy-notes.ps1`](scripts/deploy-notes.ps1).

---

## 5. Probar con Postman

| Campo | Valor |
|-------|-------|
| **Method** | `POST` |
| **URL** | `http://localhost:7800/product-requests` |
| **Header** | `Content-Type: application/json` |

**Body (raw JSON):**

```json
{
  "tipoProducto": "AHORROS",
  "numeroDocumento": "12345678",
  "nombreCliente": "Juan Perez",
  "correo": "juan@email.com"
}
```

**Respuesta esperada (éxito):** HTTP **202**

```json
{
  "requestId": "uuid-generado",
  "status": "ACCEPTED",
  "correlationId": "uuid-o-valor-del-header"
}
```

### Otros casos de prueba

| Caso | `tipoProducto` / condición | HTTP esperado |
|------|---------------------------|---------------|
| Ahorros | `AHORROS` | 202 |
| Corriente | `CORRIENTE` | 202 |
| CDT | `CDT` | 202 |
| Validación fallida | Falta `correo` o datos inválidos | 400 |
| Error en legado | `numeroDocumento: "99999999"` | 502 |

Para ejecutar todos los escenarios automáticamente:

```powershell
.\scripts\test-all-scenarios.ps1
```

---

## OpenAPI / Swagger

Especificación de la API: [`openapi/product-requests.yaml`](openapi/product-requests.yaml)

Puedes visualizarla en [editor.swagger.io](https://editor.swagger.io) importando ese archivo.

---

## Evidencias

| Qué revisar | Dónde |
|-------------|-------|
| Eventos procesados por el consumer | `logs/processed_events.log` |
| Trace de ejecución | Consola del Integration Node en Toolkit |
| Mensajes en Kafka | Tópicos `product-events` y `product-events.dlq` |

---

## Problemas frecuentes

| Problema | Solución |
|----------|----------|
| Kafka no responde | `docker compose up -d` y verifica con `.\scripts\verify-kafka.ps1` |
| HTTP 404 en la API | Confirma que `ProductIntegrationApp` está desplegada y el path es `/product-requests` |
| No hay eventos en el log | Verifica que `ProductEventConsumerApp` está desplegada y el File Output apunta a `logs/processed_events.log` |
| Errores devuelven 200 en lugar de 400/502 | Revisa que los flujos de error tengan `BuildValidationErrorReply` (400) y `BuildLegacyErrorReply` (502) antes del HTTP Reply |

---

## Documentación detallada

Para configuración nodo a nodo, arquitectura y diagramas de secuencia:

- [Guía completa del Toolkit (8 pasos)](docs/toolkit-setup.md)
- [Arquitectura de la solución](docs/architecture.md)
- [Diagramas de secuencia](docs/sequence-diagram.md)
- [Configuración del nodo Route](ace/route-config.md)
