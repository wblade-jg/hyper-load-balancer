# hyper-api-gateway

API Gateway / Reverse Proxy escrito en Rust que enruta peticiones HTTP a servicios backend utilizando balanceo de carga **Round-Robin**, con registro dinámico de servicios y health checks vía UDP.

## Características

- **Balanceo de carga Round-Robin** — distribuye las peticiones entre las instancias de un mismo servicio de forma equitativa.
- **Registro dinámico de servicios** — los servicios backend se registran automáticamente mediante una API HTTP (control plane).
- **Health checks vía UDP** — las instancias envían heartbeats periódicos para indicar que siguen activas.
- **Limpieza automática** — las instancias que no envían heartbeat en más de 10 segundos se eliminan automáticamente.
- **Estrategia de balanceo extensible** — arquitectura basada en el trait `LoadBalancingStrategy` que permite implementar nuevos algoritmos.

## Arquitectura

El gateway se compone de tres planos independientes que se ejecutan de forma concurrente:

| Plano | Puerto | Descripción |
|---|---|---|
| **Data Plane** | `8080` | Proxy frontal que recibe peticiones de los clientes y las reenvía a los servicios backend. |
| **Control Plane** | `8500` | API HTTP donde los servicios se registran (`POST /register`). |
| **Health Plane** | `8505` | Servidor UDP que escucha heartbeats de las instancias registradas. |

## Empezando

### Requisitos

- [Rust](https://www.rust-lang.org/) (edition 2024)

### Compilar

```bash
cargo build --release
```

### Ejecutar

```bash
cargo run
```

El gateway iniciará los tres servidores simultáneamente.

## Uso

### 1. Registrar un servicio

```bash
curl -X POST http://localhost:8500/register \
  -H "Content-Type: application/json" \
  -d '{"route_prefix": "/api", "port": 3000}'
```

El gateway responde con el `instance_id` asignado:

```json
{"status": "registered", "instance_id": 4}
```

### 2. Enviar peticiones al gateway

```bash
curl http://localhost:8080/api/usuarios
```

El gateway reenvía la petición a una de las instancias registradas para la ruta `/api` usando Round-Robin.

### 3. Probar con el script incluido

```bash
./scripts/service-fake.sh
```

El script registra automáticamente un servicio en `/products` y envía heartbeats UDP cada 5 segundos para mantenerlo activo. Requiere `curl` y `jq` instalados.

## API

### Gateway — `localhost:8080`

| Método | Ruta | Descripción |
|---|---|---|
| `GET` | `/<ruta>` | Reenvía la petición a una instancia del servicio registrado para esa ruta. |

### Service Registry — `localhost:8500`

| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| `POST` | `/register` | `{"route_prefix": "...", "port": <u16>}` | `{"status": "registered", "instance_id": <u64>}` |

### Health Checker — `localhost:8505` (UDP)

| Payload | Descripción |
|---|---|
| `{"id": <u64>}` | Actualiza el heartbeat de la instancia y responde con `{"id": <u64>}`. |

## Estructura del proyecto

```
gateway/
├── Cargo.toml
├── scripts/
│   └── service-fake.sh       # Script de prueba para simular un servicio backend
├── src/
│   ├── main.rs               # Punto de entrada — Data plane
│   ├── load_balancing.rs     # Trait LoadBalancingStrategy
│   ├── round_robin.rs        # Implementación RoundRobin
│   └── services/
│       ├── mod.rs            # Declaración de módulos
│       ├── instance.rs       # ServerInstance (modelo de instancia backend)
│       ├── service.rs        # Service (servicio lógico con lista de instancias)
│       ├── registry.rs       # ServiceRegistry (control plane)
│       └── health.rs         # HealthChecker (health plane UDP)
```

## Configuración

Actualmente la configuración está hardcodeada en el código fuente:

| Parámetro | Valor | Archivo |
|---|---|---|
| Puerto del gateway | `8080` | `src/main.rs` |
| Puerto del registry | `8500` | `src/main.rs` |
| Puerto del health checker | `8505` | `src/main.rs` |
| Intervalo de limpieza | `5s` | `src/main.rs` |
| Timeout de instancia | `10s` | `src/main.rs` |

## Licencia

Sin licencia especificada.
