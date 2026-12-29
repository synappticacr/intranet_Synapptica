#Requires -Version 7.4
#Requires -Modules PnP.PowerShell
<#
.SYNOPSIS
    Fase 1 de la intranet de Synapptica (módulos M1 a M6).
.DESCRIPTION
    Crea solo lo que falta; se puede ejecutar varias veces. No borra nada y no cambia
    permisos de Recursos Humanos ni de Finanzas. Ejecutar primero con -WhatIf.
.EXAMPLE
    ./Instalar-Fase1.ps1 -ClientId <guid> -MiembrosRRHH persona@synapptica.net -WhatIf
.EXAMPLE
    ./Instalar-Fase1.ps1 -ClientId <guid> -MiembrosRRHH persona@synapptica.net
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$ClientId,
    # Quiénes ven y gestionan TODAS las solicitudes internas.
    [Parameter(Mandatory)][string[]]$MiembrosRRHH,
    [string]$Tenant = 'synapptica',
    # Cambios visibles para todo el equipo: solo si se piden.
    [switch]$PublicarInicio,
    [switch]$DefinirHomeSite,
    [switch]$RegistrarPlantillas
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$base            = "https://$Tenant.sharepoint.com"
$urlAdmin        = "https://$Tenant-admin.sharepoint.com"
$urlIntranet     = $base
$urlConocimiento = "$base/sites/ConocimientoInterno"
$urlAsociados    = 'ConocimientoInterno', 'Comercial', 'Proyectos', 'RecursosHumanos', 'FinanzasyLegal' |
    ForEach-Object { "$base/sites/$_" }

$areas = 'Dirección', 'Administración', 'Finanzas', 'RR.HH.', 'Comercial', 'Desarrollo', 'Soporte', 'Proyectos'

# ---------------------------------------------------------------- utilidades
function Conectar([string]$Url) {
    Connect-PnPOnline -Url $Url -ClientId $ClientId -Interactive -ReturnConnection
}

function Get-Lista($Con, [string]$Url) {
    Get-PnPList -Identity $Url -Connection $Con -ErrorAction SilentlyContinue
}

function New-ListaSiFalta($Con, [string]$Titulo, [string]$Url, [string]$Plantilla) {
    if (Get-Lista $Con $Url) { Write-Host "  = $Titulo ya existe"; return }
    if ($PSCmdlet.ShouldProcess("$($Con.Url)/$Url", "Crear '$Titulo'")) {
        New-PnPList -Title $Titulo -Url $Url -Template $Plantilla -Connection $Con | Out-Null
    }
}

function Add-ColumnaSiFalta($Con, [string]$Lista, [string]$Interno, [string]$Titulo, [string]$Tipo, [string[]]$Opciones) {
    if ((Get-Lista $Con $Lista) -and
        (Get-PnPField -List $Lista -Connection $Con | Where-Object InternalName -EQ $Interno)) { return }
    if (-not $PSCmdlet.ShouldProcess("$($Con.Url)/$Lista", "Agregar columna '$Titulo'")) { return }
    $p = @{
        List = $Lista; InternalName = $Interno; DisplayName = $Titulo; Type = $Tipo
        AddToDefaultView = $true; Connection = $Con
    }
    if ($Opciones) { $p.Choices = $Opciones }
    Add-PnPField @p | Out-Null
}

function Add-VistaSiFalta($Con, [string]$Lista, [string]$Titulo, [string[]]$Campos, [string]$Caml) {
    if ((Get-Lista $Con $Lista) -and
        (Get-PnPView -List $Lista -Connection $Con | Where-Object Title -EQ $Titulo)) { return }
    if ($PSCmdlet.ShouldProcess("$($Con.Url)/$Lista", "Crear vista '$Titulo'")) {
        Add-PnPView -List $Lista -Title $Titulo -Fields $Campos -Query $Caml -Connection $Con | Out-Null
    }
}

function Test-Pagina($Con, [string]$Nombre) {
    [bool](Get-PnPListItem -List 'SitePages' -PageSize 500 -Connection $Con |
        Where-Object { $_['FileLeafRef'] -eq "$Nombre.aspx" })
}

function Add-ColumnasGobierno($Con, [string]$Lista) {
    Add-ColumnaSiFalta $Con $Lista 'SynArea'         'Área'             'Choice'   $areas
    Add-ColumnaSiFalta $Con $Lista 'SynDueno'        'Dueño'            'User'
    Add-ColumnaSiFalta $Con $Lista 'SynEstado'       'Estado'           'Choice'   'Borrador', 'Vigente', 'Obsoleto'
    Add-ColumnaSiFalta $Con $Lista 'SynRevisarAntes' 'Revisar antes de' 'DateTime'

    $campos = 'LinkFilename', 'SynArea', 'SynDueno', 'SynEstado', 'SynRevisarAntes'
    Add-VistaSiFalta $Con $Lista 'Vigentes' $campos `
        "<Where><Eq><FieldRef Name='SynEstado'/><Value Type='Choice'>Vigente</Value></Eq></Where>"
    Add-VistaSiFalta $Con $Lista 'Revisión vencida' $campos `
        "<Where><And><Eq><FieldRef Name='SynEstado'/><Value Type='Choice'>Vigente</Value></Eq><Lt><FieldRef Name='SynRevisarAntes'/><Value Type='DateTime'><Today/></Value></Lt></And></Where>"
}

# ---------------------------------------------------------------- conexiones
$admin    = Conectar $urlAdmin
$intranet = Conectar $urlIntranet
$conoc    = Conectar $urlConocimiento

# ---------------------------------------------------------------- hub
Write-Host "`n[Hub]" -ForegroundColor Cyan
$sitioRaiz = Get-PnPTenantSite -Identity $urlIntranet -Connection $admin
if ($sitioRaiz.IsHubSite) {
    Write-Host '  = la raíz ya es hub'
} elseif ($PSCmdlet.ShouldProcess($urlIntranet, 'Registrar como hub')) {
    Register-PnPHubSite -Site $urlIntranet -Connection $admin | Out-Null
}

foreach ($url in $urlAsociados) {
    $sitio = Get-PnPTenantSite -Identity $url -Connection $admin
    if ($sitio.HubSiteId -and $sitio.HubSiteId -ne [guid]::Empty) {
        Write-Host "  = $url ya pertenece a un hub (no se cambia)"
    } elseif ($PSCmdlet.ShouldProcess($url, 'Asociar al hub')) {
        Add-PnPHubSiteAssociation -Site $url -HubSite $urlIntranet -Connection $admin
    }
}

$menu = [ordered]@{
    'Conocimiento' = $urlConocimiento
    'Comercial'    = "$base/sites/Comercial"
    'Proyectos'    = "$base/sites/Proyectos"
    'Solicitudes'  = "$urlIntranet/Lists/Solicitudes"
}
$nodos = @(Get-PnPNavigationNode -Location TopNavigationBar -Connection $intranet)
foreach ($titulo in $menu.Keys) {
    if ($nodos | Where-Object Title -EQ $titulo) { continue }
    if ($PSCmdlet.ShouldProcess($urlIntranet, "Agregar '$titulo' al menú")) {
        Add-PnPNavigationNode -Location TopNavigationBar -Title $titulo -Url $menu[$titulo] -Connection $intranet | Out-Null
    }
}

# ---------------------------------------------------------------- M3 procesos y políticas
Write-Host "`n[M3 Procesos y políticas]" -ForegroundColor Cyan
Add-ColumnasGobierno $conoc 'SitePages'
New-ListaSiFalta     $conoc 'Políticas' 'Politicas' 'DocumentLibrary'
Add-ColumnasGobierno $conoc 'Politicas'

# Procesos ya publicados: solo se marca el área. Estado, dueño y fecha los decide cada líder.
if (Get-PnPField -List 'SitePages' -Connection $conoc | Where-Object InternalName -EQ 'SynArea') {
    Get-PnPListItem -List 'SitePages' -PageSize 500 -Connection $conoc |
        Where-Object { $_['FileLeafRef'] -like 'Proceso*' -and -not $_['SynArea'] } |
        ForEach-Object {
            if ($PSCmdlet.ShouldProcess($_['FileLeafRef'], 'Marcar área Desarrollo')) {
                Set-PnPListItem -List 'SitePages' -Identity $_.Id -Values @{ SynArea = 'Desarrollo' } `
                    -UpdateType SystemUpdate -Connection $conoc | Out-Null
            }
        }
}

# ---------------------------------------------------------------- M5 solicitudes internas
Write-Host "`n[M5 Solicitudes internas]" -ForegroundColor Cyan
New-ListaSiFalta $intranet 'Solicitudes' 'Lists/Solicitudes' 'GenericList'
$sol = 'Lists/Solicitudes'
Add-ColumnaSiFalta $intranet $sol 'SynTipo'      'Tipo'      'Choice' 'Vacaciones', 'Permiso', 'Constancia salarial', 'Alta de persona', 'Baja de persona', 'Compra'
Add-ColumnaSiFalta $intranet $sol 'SynDesde'     'Desde'     'DateTime'
Add-ColumnaSiFalta $intranet $sol 'SynHasta'     'Hasta'     'DateTime'
Add-ColumnaSiFalta $intranet $sol 'SynDetalle'   'Detalle (sin datos médicos)' 'Note'
Add-ColumnaSiFalta $intranet $sol 'SynAprobador' 'Aprobador' 'User'
Add-ColumnaSiFalta $intranet $sol 'SynResultado' 'Resultado' 'Choice' 'Pendiente', 'Aprobada', 'Rechazada'

# Privacidad: cada persona crea y ve solo lo suyo; RR.HH. ve todo.
# No usar el nivel "Editar": incluye "Administrar listas", que se salta el filtro por autor.
$rolCrear = 'SYN Crear solicitudes'
$roles    = Get-PnPRoleDefinition -Connection $intranet
if (-not ($roles | Where-Object Name -EQ $rolCrear)) {
    $lectura = $roles | Where-Object RoleTypeKind -EQ 'Reader'
    if ($PSCmdlet.ShouldProcess($urlIntranet, "Crear nivel de permiso '$rolCrear'")) {
        Add-PnPRoleDefinition -RoleName $rolCrear -Clone $lectura.Name -Include AddListItems `
            -Description 'Leer y crear elementos, sin editarlos' -Connection $intranet | Out-Null
    }
}
$rolTotal = ($roles | Where-Object RoleTypeKind -EQ 'Administrator').Name   # nombre según idioma

$grupoRRHH = 'SYN RRHH'
if (-not (Get-PnPGroup -Connection $intranet | Where-Object Title -EQ $grupoRRHH)) {
    if ($PSCmdlet.ShouldProcess($urlIntranet, "Crear grupo '$grupoRRHH'")) {
        New-PnPGroup -Title $grupoRRHH -Connection $intranet | Out-Null
    }
}
foreach ($persona in $MiembrosRRHH) {
    if ($PSCmdlet.ShouldProcess($grupoRRHH, "Agregar a $persona")) {
        Add-PnPGroupMember -Group $grupoRRHH -LoginName $persona -Connection $intranet | Out-Null
    }
}

$lista = Get-Lista $intranet $sol
if ($lista -and $PSCmdlet.ShouldProcess("$urlIntranet/$sol", 'Restringir permisos de la lista')) {
    Set-PnPList -Identity $sol -BreakRoleInheritance -ReadSecurity AllUsersReadAccessOnItemsTheyCreate `
        -WriteSecurity WriteOnlyMyItems -Connection $intranet | Out-Null

    # "Todos excepto usuarios externos"
    $todos = "c:0-.f|rolemanager|spo-grid-all-users/$(Get-PnPTenantId -Connection $intranet)"
    Set-PnPListPermission -Identity $sol -User $todos -AddRole $rolCrear -Connection $intranet
    Set-PnPListPermission -Identity $sol -Group $grupoRRHH -AddRole $rolTotal -Connection $intranet
    $propietarios = Get-PnPGroup -AssociatedOwnerGroup -Connection $intranet
    Set-PnPListPermission -Identity $sol -Group $propietarios -AddRole $rolTotal -Connection $intranet
}

# ---------------------------------------------------------------- M6 plantillas y marca
Write-Host "`n[M6 Plantillas y marca]" -ForegroundColor Cyan
New-ListaSiFalta $intranet 'Plantillas' 'Plantillas' 'DocumentLibrary'
Add-ColumnaSiFalta $intranet 'Plantillas' 'SynArea' 'Área' 'Choice' $areas
if ($RegistrarPlantillas -and $PSCmdlet.ShouldProcess("$urlIntranet/Plantillas", 'Registrar como biblioteca de plantillas de la organización')) {
    try {
        Add-PnPOrgAssetsLibrary -LibraryUrl "$urlIntranet/Plantillas" -OrgAssetType OfficeTemplateLibrary `
            -CdnType Private -Connection $admin
    } catch {
        Write-Warning "No se registró la biblioteca (revisar licencia o si ya estaba): $($_.Exception.Message)"
    }
}

# ---------------------------------------------------------------- M2 noticias / eventos
Write-Host "`n[M2 Noticias y eventos]" -ForegroundColor Cyan
New-ListaSiFalta $intranet 'Eventos' 'Lists/Eventos' 'Events'

# ---------------------------------------------------------------- M4 directorio
Write-Host "`n[M4 Directorio]" -ForegroundColor Cyan
if (-not (Test-Pagina $intranet 'Directorio') -and $PSCmdlet.ShouldProcess($urlIntranet, "Crear página 'Directorio' (borrador)")) {
    Add-PnPPage -Name 'Directorio' -LayoutType Article -Connection $intranet | Out-Null
    Add-PnPPageSection -Page 'Directorio' -SectionTemplate OneColumn -Order 1 -Connection $intranet
    Add-PnPPageWebPart -Page 'Directorio' -DefaultWebPartType People -Section 1 -Column 1 -Connection $intranet | Out-Null
}

# ---------------------------------------------------------------- M1 inicio
Write-Host "`n[M1 Inicio]" -ForegroundColor Cyan
$inicio = 'Inicio-intranet'
if (Test-Pagina $intranet $inicio) {
    Write-Host "  = $inicio ya existe (no se sobrescribe)"
} elseif ($PSCmdlet.ShouldProcess($urlIntranet, "Crear página '$inicio' (borrador)")) {
    Add-PnPPage -Name $inicio -LayoutType Article -HeaderLayoutType NoImage -Connection $intranet | Out-Null
    Add-PnPPageSection -Page $inicio -SectionTemplate TwoColumnLeft -Order 1 -Connection $intranet
    Add-PnPPageSection -Page $inicio -SectionTemplate TwoColumn     -Order 2 -Connection $intranet
    Add-PnPPageSection -Page $inicio -SectionTemplate OneColumn     -Order 3 -Connection $intranet

    $accesos = @"
<h3>Accesos directos</h3>
<ul>
<li><a href="https://outlook.office.com">Correo</a></li>
<li><a href="https://teams.microsoft.com">Teams</a></li>
<li><a href="$urlIntranet/Lists/Solicitudes">Pedir vacaciones, permiso o constancia</a></li>
<li><a href="$urlConocimiento">Procesos y políticas</a></li>
</ul>
"@
    Add-PnPPageWebPart  -Page $inicio -DefaultWebPartType NewsReel -Section 1 -Column 1 -Connection $intranet | Out-Null
    Add-PnPPageTextPart -Page $inicio -Text $accesos              -Section 1 -Column 2 -Connection $intranet | Out-Null
    Add-PnPPageWebPart  -Page $inicio -DefaultWebPartType Events  -Section 2 -Column 1 -Connection $intranet | Out-Null
    Add-PnPPageWebPart  -Page $inicio -DefaultWebPartType ContentRollup -Section 2 -Column 2 -Connection $intranet | Out-Null
    Add-PnPPageWebPart  -Page $inicio -DefaultWebPartType People  -Section 3 -Column 1 -Connection $intranet | Out-Null
}

if ($PublicarInicio -and $PSCmdlet.ShouldProcess($urlIntranet, "Publicar '$inicio' y usarla como página principal")) {
    Set-PnPPage -Identity $inicio -Publish -Connection $intranet | Out-Null
    Set-PnPPage -Identity 'Directorio' -Publish -Connection $intranet | Out-Null
    Set-PnPHomePage -RootFolderRelativeUrl "SitePages/$inicio.aspx" -Connection $intranet
}

if ($DefinirHomeSite -and $PSCmdlet.ShouldProcess($urlIntranet, 'Definir como home site de la organización')) {
    Set-PnPHomeSite -HomeSiteUrl $urlIntranet -Connection $admin
}

Write-Host "`nListo. Pasos manuales: ver scripts/README.md" -ForegroundColor Green
