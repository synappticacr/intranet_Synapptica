# Intranet Synapptica: diseño de remodelación sobre SharePoint

> Estado: **propuesta para revisión** · Fecha: 2026-12-29 · Base: `synapptica.sharepoint.com`
>
> Alcance del diagnóstico: lectura de sitios, bibliotecas y algunas páginas con una cuenta de dirección.
> **No** se revisaron permisos, analítica de uso, licencias ni la relación de cada sitio con Teams.

## 1. Tesis

El problema no es que falte estructura, sino que sobra. Hay al menos **16 sitios** para un equipo de unas
13 a 15 personas (estimación), varios sin contenido, y parte del trabajo real vive en OneDrive personal y
en archivos de chat.

**Remodelar = consolidar, proteger y publicar.** No es construir más sitios.

## 2. Diagnóstico

| # | Hallazgo | Consecuencia | Prioridad |
|---|----------|--------------|-----------|
| 1 | Sitios de RR.HH. y Finanzas guardan expedientes y planillas; sus permisos no están verificados | Una buena búsqueda expone lo que esté mal compartido | 🔴 Antes de lanzar |
| 2 | Páginas de plantilla de Microsoft con datos ficticios (p. ej. «Contoso») | Resta credibilidad | 🔴 |
| 3 | Documentos comerciales, plantillas y planificación en OneDrive personal | Dependencia de una persona; nadie más los encuentra | 🔴 |
| 4 | La biblioteca raíz, *academy*, *comunicados* y *Soporte Técnico* no tienen archivos | Sitios que mantener sin valor | 🟠 |
| 5 | La documentación de un mismo producto está repartida en varios sitios | No hay fuente única | 🟠 |
| 6 | Carpetas de planillas CCSS duplicadas en dos rutas de Finanzas | Riesgo de usar la versión equivocada | 🟠 |
| 7 | Perfiles de directorio incompletos (jefatura sin asignar) | El organigrama saldría mal | 🟠 |
| 8 | Los diagramas de los procesos publicados son imágenes generadas | No se pueden buscar ni editar | 🟡 |

**Lo que sí sirve y se conserva:** las bibliotecas de Comercial, Finanzas, RR.HH., Proyectos y Desarrollo ya
tienen uso, y *Conocimiento Interno* tiene tres procesos de Desarrollo recientes. Son la semilla del módulo más
importante.

## 3. Arquitectura de información

Un sitio por **frontera de confidencialidad**, no por departamento. Todos asociados a un *hub*.

```mermaid
flowchart TB
    H["🏠 Intranet (sitio raíz)<br/>Home site + Hub<br/>Todos leen"]
    C["📚 Conocimiento<br/>Procesos, políticas, onboarding<br/>Todos leen"]
    V["💼 Comercial<br/>Clientes, ofertas, SICOP, partners<br/>Comercial + Dirección"]
    E["🛠️ Entrega<br/>Productos, proyectos, soporte<br/>Técnicos + Dirección"]
    P["🔒 Personas<br/>Expedientes<br/>RR.HH. + Dirección"]
    F["🔒 Administración y Finanzas<br/>Contabilidad, contratos, compras<br/>Finanzas + Dirección"]
    H --- C
    H --- V
    H --- E
    H --- P
    H --- F
    D[("Dynamics 365<br/>CRM")] -. enlace .-> H
    T[("Sistema de tickets")] -. enlace .-> H
```

### Destino de cada sitio actual

| Sitio actual | Destino |
|---|---|
| Raíz | **Intranet** |
| comunicados | Noticias de Intranet; archivar |
| Corporativo | Marca y plantillas → Intranet · Compras, administración y bodega → Administración y Finanzas |
| ConocimientoInterno | **Conocimiento** |
| academy | Conocimiento; archivar |
| Comercial | **Comercial** (se mantiene) |
| RecursosHumanos | **Personas** (solo lo confidencial; las políticas pasan a Conocimiento) |
| FinanzasyLegal, OficinaSynapptica-Contabilidad | **Administración y Finanzas** |
| Proyectos, Desarrollo, SoporteTécnico, Qmatic, Qmatic-Monseñor, Synappsis, OficinaSynapptica | **Entrega**, ordenado por producto y cliente |

⚠️ Antes de mover o archivar: confirmar si el sitio está conectado a un equipo de Teams y revisar enlaces
compartidos. Primero **solo lectura** durante 60 días; borrar después. *OficinaSynapptica* tiene actividad
reciente: se migra al final y con aviso.

## 4. Módulos

### Fase 1: mínimo funcional

| Módulo | Qué incluye | Cómo en SharePoint | Dueño sugerido | Se mide por |
|---|---|---|---|---|
| **M1 Inicio** | Noticias, accesos directos, eventos, personas | Página principal, web parts nativos | Dirección | Visitas semanales / personas |
| **M2 Noticias** | Comunicados, logros, cambios | Publicaciones de noticias, reflejadas en Teams | Administración | ≥ 2 por mes |
| **M3 Procesos y políticas** | Procesos por área, políticas, versiones, fecha de revisión | Páginas + columnas de metadatos + aprobación de página | Líder de cada área | % con dueño y revisión vigente |
| **M4 Personas y directorio** | Quién hace qué, organigrama, contacto | Web parts Personas y Organigrama sobre Entra ID | RR.HH. | Perfiles completos |
| **M5 Solicitudes internas** | Vacaciones, permisos, constancias, altas y bajas | Listas + Aprobaciones de Teams / Power Automate | RR.HH. | Tiempo de respuesta |
| **M6 Plantillas y marca** | Ofertas, propuestas, cartas, acciones de personal, logos | Biblioteca de activos de la organización | Comercial + Administración | Plantillas fuera de OneDrive |

### Fase 2: operación del negocio

| Módulo | Qué incluye | Cómo | Dueño sugerido |
|---|---|---|---|
| **M7 Clientes y proyectos** | Ficha por cliente: producto, responsable, estado, SLA, enlaces | Lista de Microsoft + vistas. **No** es un CRM | Comercial + Entrega |
| **M8 Operación y soporte** | Cadencia RUN / CHANGE, runbooks, salida a producción, *rollback* | Páginas + biblioteca en Entrega | Liderazgo técnico |
| **M9 Vencimientos** | Certificados, licencias, contratos, garantías, acuerdos con partners | Lista + recordatorios a 60, 30 y 7 días | CTO + Administración |
| **M10 Onboarding y capacitación** | Ruta del primer mes, videos, manuales por producto | Lista de tareas + páginas | RR.HH. + líderes |

M9 es probablemente el de mejor retorno: es barato y evita un incidente por un certificado o contrato vencido.

### Lo que NO se construye

| Tentación | Por qué no | En su lugar |
|---|---|---|
| CRM en listas | Ya hay Dynamics 365 | Enlace y vista en M7 |
| Mesa de ayuda propia | Ya existe un proceso con tickets | Enlace; el proceso se documenta en M3 |
| Gestión de sprints | Es del sistema de desarrollo | Enlace |
| Foro o muro social | Con este tamaño, Teams basta | Canal de Teams |
| Desarrollo SPFx a medida | Costo de mantenimiento sin necesidad clara | Web parts nativos |

## 5. Página de inicio

```text
┌────────────────────────────────────────────────────────────────┐
│ SYNAPPTICA   Inicio · Conocimiento · Comercial · Entrega · 🔍  │
├──────────────────────────────────┬─────────────────────────────┤
│  NOTICIA DESTACADA               │  ACCESOS DIRECTOS           │
│                                  │  Dynamics · Tickets · Correo│
│                                  │  Teams · Synappsis          │
├──────────────────────────────────┼─────────────────────────────┤
│  Más noticias (3)                │  Pedir: vacaciones ·        │
│                                  │  constancia · compra        │
├──────────────────────────────────┼─────────────────────────────┤
│  Procesos actualizados           │  Próximos eventos           │
├──────────────────────────────────┴─────────────────────────────┤
│  Equipo: nuevos ingresos · cumpleaños · directorio             │
└────────────────────────────────────────────────────────────────┘
```

Regla: si un bloque no tiene dueño que lo actualice, no se publica.

## 6. Gobierno

### Permisos

| Grupo | Intranet | Conocimiento | Comercial | Entrega | Personas | Adm. y Finanzas |
|---|---|---|---|---|---|---|
| Todos | Lee | Lee | – | – | – | – |
| Editores designados | Edita | Edita su área | – | – | – | – |
| Comercial | Lee | Lee | Edita | Lee | – | – |
| Técnicos | Lee | Lee | – | Edita | – | – |
| RR.HH. | Edita | Edita su área | – | – | Edita | – |
| Finanzas | Lee | Lee | – | – | – | Edita |
| Dirección | Propietario | Propietario | Edita | Edita | Lee | Edita |

- Permisos **solo por grupo**, nunca por persona ni por carpeta suelta.
- Personas y Administración: sin enlaces anónimos, sin invitados externos y con MFA.
- Cada quien ve **su** expediente por una solicitud, no con acceso a la biblioteca.

### Metadatos mínimos (en lugar de más carpetas)

`Área` · `Dueño` · `Estado` (Borrador, Vigente, Obsoleto) · `Revisar antes de` · `Producto` · `Cliente` ·
`Razón social` (hay expedientes de Synapptica y de Infinity Code)

## 7. Hoja de ruta

Las duraciones son un supuesto (una persona a medio tiempo más dueños de área), no un compromiso.

| Fase | Duración | Entregables | Criterio de salida |
|---|---|---|---|
| **0 Asegurar** | 1 semana | Revisión de permisos, inventario, dueños, quitar páginas de plantilla | Nadie ve lo que no debe |
| **1 Mínimo funcional** | 2 a 3 semanas | Hub, M1 a M6, tres procesos existentes migrados | El equipo pide vacaciones y encuentra un proceso sin preguntar |
| **2 Operación** | 3 a 4 semanas | M7 a M10, migración a Entrega | Vencimientos con alerta activa |
| **3 Adopción** | Continua | Revisión trimestral, archivo de sitios viejos | Indicadores de M1 a M3 sostenidos |

## 8. Consideraciones de plataforma (2026)

Tomado de resultados de búsqueda; **falta confirmarlo en el Message Center del inquilino**.

- La [nueva experiencia de SharePoint](https://mc.merill.net/message/MC1240699) se desplegó a mediados de 2026.
  Conviene diseñar sobre ella.
- El [sitio principal (*home site*)](https://learn.microsoft.com/en-us/sharepoint/home-sites-improvements) se
  puede configurar desde el centro de administración, y la app de Viva Connections en Teams pasa a llamarse
  SharePoint.
- Las [alertas de SharePoint se retiraron](https://support.microsoft.com/sharepoint/admin/sharepoint-alerts-retirement)
  en 2026: usar Power Automate, reglas o seguimiento de noticias. InfoPath también se retiró.
- Los conectores *premium* de Power Automate (por ejemplo, Dataverse) pueden requerir licencia adicional.

## 9. Decisiones pendientes

1. ¿Qué plan de Microsoft 365 hay? (define aprobaciones, etiquetas de confidencialidad y Copilot)
2. ¿Infinity Code comparte la intranet o necesita separación?
3. ¿Habrá clientes o partners como invitados?
4. ¿Cuál es el sistema de tickets y de gestión de desarrollo que se va a enlazar?
5. ¿Quién es dueño de la intranet? Sin un nombre, no dura.
