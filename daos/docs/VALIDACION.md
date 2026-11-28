# Validación de la solución integrada

Último cierre funcional: **28/11/2026**. Aplicación S01–S04 basada en la versión S04 compartida en DAOS.zip, con Java 21, Spring Boot 3.3.5, Maven Wrapper 3.10.0 y MySQL Community Server 8.0.46.

## Pruebas automatizadas con MySQL

Se ejecutó desde el proyecto:

```powershell
.\mvnw.cmd clean verify
```

Resultado comprobado en los informes Surefire del 28/11/2026, 17:10 (Argentina): **38 pruebas ejecutadas, 0 fallos, 0 errores y 0 omitidas; BUILD SUCCESS**. Los informes se generan en `target/surefire-reports`; `target` no se distribuye.

La suite usa exclusivamente `02-BocchieriDiazLaggerDiaz_pruebas`. Antes de limpiar registros, comprueba el nombre de la base conectada. El reloj de los tests está fijado al 25/11/2026; la aplicación normal utiliza la fecha actual de Argentina.

La cobertura incluye:

- Los seis casos mínimos de cada módulo: creación, consulta por identificador, listado filtrado, entrada inválida, recurso inexistente y conflicto de negocio.
- Los dos recorridos integrados de facturación/pago y mantenimiento con reapertura y segunda resolución.
- Reversión ante fallos inducidos después de insertar un pago o un informe, comprobando persistencia y estados en MySQL.
- Emisión mensual, pago y resolución concurrentes: una creación y un conflicto, conservando un único registro válido.
- Vencimiento al último día del mes, estado efectivo VENCIDA y sus filtros, reemisión tras anular, conservación del importe emitido, vigencia del contrato y continuidad del seguimiento.
- Enlaces `self` de las colecciones con sus filtros, enlaces entre recursos y contrato OpenAPI.

## Ejecución desde Eclipse STS

Se importó el proyecto Maven en Spring Tools for Eclipse 5.1.1 con JDK 21. Después de instalar Lombok para ese IDE y limpiar el proyecto, la compilación quedó sin errores y la aplicación arrancó en el puerto 8081. Swagger UI mostró los endpoints y permitió realizar las solicitudes descritas abajo.

Los archivos `.project`, `.classpath` y `.settings/org.eclipse.jdt.core.prefs` se incluyen con el nombre académico y referencias portables a JavaSE-21 y Maven. Las conexiones y contraseñas se configuran mediante variables de entorno de cada equipo.

## Comprobaciones HTTP manuales del 28/11/2026

Se realizaron desde Swagger UI contra la aplicación iniciada en STS y conectada al esquema de pruebas. Los identificadores siguientes son los obtenidos en esa ejecución; al repetir los casos deben usarse los nuevos IDs devueltos por los POST.

| Módulo | Operación principal | Consulta por ID | Listado filtrado | Datos inválidos | Recurso inexistente | Conflicto |
| --- | --- | --- | --- | --- | --- | --- |
| S01 Facturas | 201 | 200 | 200 | 400 | 404 | 409 |
| S02 Pagos | 201 | 200 | 200 | 400 | 404 | 409 |
| S03 Incidentes | 201 | 200 | 200 | 400 | 404 | 409 |
| S04 Informes | 201 | 200 | 200 | 400 | 404 | 409 |

### S01 — Facturas

- `POST /facturas` con contrato 1 y período `2026-12`, omitiendo importe: factura **94**, importe **450000**, vencimiento **2026-12-10** y estado **PENDIENTE**.
- `GET /facturas/94`: datos coincidentes y enlaces `self` y `contrato`.
- `GET /facturas?contratoId=1&periodo=2026-12`: incluye la factura 94.
- Período `2026-13`: 400. Importe explícito 0: 400.
- `GET /facturas/0`: 404.
- Repetir la mensual para contrato 1 y período `2026-12`: 409.

El fragmento de enlace registrado manualmente corresponde al `self` del recurso `/facturas/94`. La conservación de filtros en el `self` de la colección está comprobada por la prueba automatizada `S01Facturas.listadoFiltrado`; no se atribuye esa comprobación al fragmento manual.

### S02 — Pagos y recorrido integrado de facturación

- `POST /pagos` con factura 94, medio `EFECTIVO`, importe pagado **450000** e interés **0**: pago **41**, respuesta 201.
- `GET /pagos/41`: 200 y `facturaId=94`.
- `GET /pagos?facturaId=94`: 200 y un solo pago.
- Importe pagado 0: 400. `GET /pagos/0`: 404.
- Repetir el pago válido: 409, por factura ya pagada.
- La factura 94 quedó **PAGADA**, con enlace hacia el pago 41. Después de los rechazos se conservó un único pago.

### S03 — Incidentes

- Alta con contrato 1, título y descripción, categoría `PLOMERIA` y prioridad `MEDIA`: incidente **67**, respuesta 201 y estado **ABIERTO**.
- Consulta por ID, historial inicial y listado filtrado: 200. El historial comenzó con una entrada de estado anterior `null` a `ABIERTO`.
- Título vacío: 400. `GET /incidentes/0`: 404.
- Intento de pasar directamente a `RESUELTO` mediante PATCH: 409. Se conservaron estado ABIERTO e historial inicial.
- Al finalizar el recorrido de mantenimiento, `GET /incidentes?contratoId=1&estado=RESUELTO` incluyó el incidente 67 y el `self` conservó los filtros.

### S04 — Informes y recorrido integrado de mantenimiento

1. Iniciar atención del incidente 67: 200 y estado `EN_PROCESO`.
2. Registrar resolución con trabajo y responsable, costo 0: 201, informe **41**, incidente `RESUELTO` y tres entradas de historial.
3. Repetir la resolución mientras estaba resuelto: 409, conservando las tres entradas.
4. Reabrir e iniciar nuevamente la atención: 200 en cada transición.
5. Registrar otra resolución: 201, informe **42**. Se conservaron ambos informes y el historial completo de **6 entradas**.

`GET /informes-resolucion/41` respondió 200 con `incidenteId=67`. Descripción del trabajo vacía respondió 400 y `GET /informes-resolucion/0`, 404. La comprobación final de `GET /informes-resolucion?incidenteId=67` conservó los dos informes y el `self` con el filtro; el historial siguió teniendo seis entradas después de los rechazos.

Los identificadores de pago e informe pertenecen a recursos diferentes: pago 41 e informe 41 no representan la misma entidad.

## Solicitudes reproducibles y registro previo

`pruebas/HogarYA.postman_collection.json` y `pruebas/casos-curl.txt` incluyen las solicitudes, datos previos y resultados esperados. La colección contiene 24 casos individuales, una preparación de atención y los pasos de ambos recorridos integrados, con captura automática de IDs para las solicitudes posteriores.

La colección ya se ejecutó mediante un cliente HTTP contra el JAR; su registro previo está en `pruebas/resultado-ejecucion.txt`. Esa ejecución terminó con dos facturas, dos pagos, un incidente, seis historiales y dos informes. La compilación y las 38 pruebas también se repitieron el 26/11 desde la copia del proyecto utilizada para la entrega.

La tanda manual del 28/11 utilizó Swagger UI. No se declara una importación visual en Postman: se entrega su colección exportada para reproducir los casos, además de los comandos cURL. Los rechazos por recursos inexistentes de S01/S02 en esa tanda se comprobaron consultando IDs 0; la colección comprueba también la ausencia de recursos relacionados al crear.
