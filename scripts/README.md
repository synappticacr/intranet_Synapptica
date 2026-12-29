# Instalación de la Fase 1

Implementa los módulos M1 a M6 de [el diseño](../docs/diseno-intranet.md).

> ⚠️ **No se ha ejecutado contra ningún inquilino.** Ejecutar primero con `-WhatIf` y revisar la salida.

## Antes de empezar (Fase 0)

El script **no** revisa ni corrige permisos de Recursos Humanos o Finanzas. Hacerlo antes de anunciar la intranet.

## Requisitos

- PowerShell 7.4 o superior.
- Rol de administrador de SharePoint.
- Una app de Entra ID propia para PnP (se crea una sola vez; requiere quien pueda dar consentimiento).

```powershell
Install-Module PnP.PowerShell -Scope CurrentUser
```

```powershell
Register-PnPEntraIDAppForInteractiveLogin -ApplicationName "PnP Synapptica" -Tenant synapptica.onmicrosoft.com
```

El segundo comando muestra el **ClientId** que pide el script. Cambiar el dominio si el inquilino usa otro.

## Ejecución

Simulación:

```powershell
./Instalar-Fase1.ps1 -ClientId <guid> -MiembrosRRHH rrhh@synapptica.net -WhatIf
```

Instalación (deja las páginas en borrador):

```powershell
./Instalar-Fase1.ps1 -ClientId <guid> -MiembrosRRHH rrhh@synapptica.net
```

Publicación, cuando las páginas estén revisadas:

```powershell
./Instalar-Fase1.ps1 -ClientId <guid> -MiembrosRRHH rrhh@synapptica.net -PublicarInicio -DefinirHomeSite
```

`-RegistrarPlantillas` es opcional: registra la biblioteca como fuente de plantillas de Office (depende de la licencia).

## Qué cambia

| Módulo | Cambio |
|---|---|
| Hub | La raíz pasa a ser hub; se asocian cinco sitios (heredan la barra del hub, no sus permisos) |
| M1 | Página `Inicio-intranet` en borrador; la página principal actual no se toca sin `-PublicarInicio` |
| M2 | Lista `Eventos` |
| M3 | Columnas y vistas en las páginas de Conocimiento; biblioteca `Políticas` |
| M4 | Página `Directorio` en borrador |
| M5 | Lista `Solicitudes` con permisos propios y grupo `SYN RRHH` |
| M6 | Biblioteca `Plantillas` |

## Pasos manuales

1. **Flujo de solicitudes** (Power Automate, conectores estándar): al crear un elemento en `Solicitudes`,
   poner `Resultado = Pendiente`, pedir aprobación en Teams y escribir el resultado. El flujo debe
   **sobrescribir** `Resultado` y `Aprobador`: quien crea la solicitud puede rellenarlos en el formulario.
2. **Aprobación de páginas** en Conocimiento: configurarla desde la biblioteca *Páginas del sitio*.
3. **Directorio:** completar puesto, área y jefatura en Entra ID; agregar el web part *Organigrama* y elegir
   las personas en el web part *Personas*.
4. **Inicio:** agregar los enlaces a Dynamics 365, al sistema de tickets y a Synappsis.
5. **Procesos:** cada líder asigna dueño, estado y fecha de revisión a los suyos.
6. **Plantillas:** mover los machotes desde OneDrive y *Corporativo*.
7. **Limpieza:** quitar las páginas de ejemplo con datos ficticios.

## Verificación

- Con una cuenta sin privilegios: crear una solicitud y confirmar que **no** se ven las de otras personas
  ni se puede editar la propia.
- Con una cuenta de RR.HH.: confirmar que se ven todas.

## Revertir

El script no borra contenido. Lo creado se quita a mano; el hub se deshace con
`Remove-PnPHubSiteAssociation` y `Unregister-PnPHubSite`.
