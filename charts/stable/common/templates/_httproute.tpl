{{/* Renders the HTTPRoute objects required by the chart */}}
{{- define "common.httproute" -}}
  {{- /* Generate named routes as required */ -}}
  {{- range $name, $route := .Values.httproute }}
    {{- if $route.enabled -}}
      {{- $routeValues := deepCopy $route -}}

      {{/* set defaults */}}
      {{- if and (not $routeValues.nameOverride) (ne $name (include "common.httproute.primary" $)) -}}
        {{- $_ := set $routeValues "nameOverride" $name -}}
      {{- end -}}

      {{- $_ := set $ "ObjectValues" (dict "httproute" $routeValues) -}}
      {{- include "common.classes.httproute" $ }}
    {{- end }}
  {{- end }}
{{- end }}

{{/* Return the name of the primary httproute object */}}
{{- define "common.httproute.primary" -}}
  {{- $enabledRoutes := dict -}}
  {{- range $name, $route := .Values.httproute -}}
    {{- if $route.enabled -}}
      {{- $_ := set $enabledRoutes $name . -}}
    {{- end -}}
  {{- end -}}

  {{- $result := "" -}}
  {{- range $name, $route := $enabledRoutes -}}
    {{- if and (hasKey $route "primary") $route.primary -}}
      {{- $result = $name -}}
    {{- end -}}
  {{- end -}}

  {{- if not $result -}}
    {{- $result = keys $enabledRoutes | first -}}
  {{- end -}}
  {{- $result -}}
{{- end -}}
