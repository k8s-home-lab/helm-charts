{{/*
This template serves as a blueprint for all HTTPRoute objects that are created
within the common library.
*/}}
{{- define "common.classes.httproute" -}}
  {{- $fullName := include "common.names.fullname" . -}}
  {{- $routeName := $fullName -}}
  {{- $values := .Values.httproute -}}

  {{- if hasKey . "ObjectValues" -}}
    {{- with .ObjectValues.httproute -}}
      {{- $values = . -}}
    {{- end -}}
  {{- end -}}

  {{- if and (hasKey $values "nameOverride") $values.nameOverride -}}
    {{- $routeName = printf "%v-%v" $routeName $values.nameOverride -}}
  {{- end -}}

  {{- $primaryService := get .Values.service (include "common.service.primary" .) -}}
  {{- $defaultServiceName := $fullName -}}
  {{- if and (hasKey $primaryService "nameOverride") $primaryService.nameOverride -}}
    {{- $defaultServiceName = printf "%v-%v" $defaultServiceName $primaryService.nameOverride -}}
  {{- end -}}
  {{- $defaultServicePort := get $primaryService.ports (include "common.classes.service.ports.primary" (dict "values" $primaryService)) -}}
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: {{ $routeName }}
  {{- if $values.namespace }}
  namespace: {{ tpl $values.namespace $ | quote }}
  {{- end }}
  {{- with (merge ($values.labels | default dict) (include "common.labels" $ | fromYaml)) }}
  labels: {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with (merge ($values.annotations | default dict) (include "common.annotations" $ | fromYaml)) }}
  annotations: {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  {{- if $values.parentRefs }}
  parentRefs:
    {{- range $values.parentRefs }}
    - name: {{ tpl .name $ | quote }}
      {{- if .namespace }}
      namespace: {{ tpl .namespace $ | quote }}
      {{- end }}
      {{- if .group }}
      group: {{ .group | quote }}
      {{- end }}
      {{- if .kind }}
      kind: {{ .kind | quote }}
      {{- end }}
      {{- if .sectionName }}
      sectionName: {{ .sectionName | quote }}
      {{- end }}
      {{- if .port }}
      port: {{ .port }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if $values.hostnames }}
  hostnames:
    {{- range $values.hostnames }}
    - {{ tpl . $ | quote }}
    {{- end }}
  {{- end }}
  rules:
    {{- range $values.rules }}
    - {{- if .name }}
      name: {{ .name | quote }}
      {{- end }}
      {{- if .matches }}
      matches:
        {{- range .matches }}
        - path:
            type: {{ default "PathPrefix" .pathType }}
            value: {{ tpl .path $ | quote }}
          {{- if .method }}
          method: {{ .method }}
          {{- end }}
          {{- if .headers }}
          headers:
            {{- toYaml .headers | nindent 12 }}
          {{- end }}
          {{- if .queryParams }}
          queryParams:
            {{- toYaml .queryParams | nindent 12 }}
          {{- end }}
        {{- end }}
      {{- end }}
      {{- if .filters }}
      filters:
        {{- toYaml .filters | nindent 8 }}
      {{- end }}
      {{- $backends := .backends -}}
      {{- if not $backends }}
        {{- $service := $defaultServiceName -}}
        {{- $port := $defaultServicePort.port -}}
        {{- if .service -}}
          {{- $service = default $service .service.name -}}
          {{- $port = default $port .service.port -}}
        {{- end }}
        {{- $backends = list (dict "name" $service "port" $port) -}}
      {{- end }}
      backendRefs:
        {{- range $backends }}
        {{- $bName := $defaultServiceName -}}
        {{- $bPort := $defaultServicePort.port -}}
        {{- if kindIs "map" . -}}
          {{- $bName = default $bName .name -}}
          {{- $bPort = default $bPort .port -}}
        {{- end }}
        - name: {{ tpl (printf "%v" $bName) $ | quote }}
          port: {{ $bPort }}
          {{- if and (kindIs "map" .) .weight }}
          weight: {{ .weight }}
          {{- end }}
          {{- if and (kindIs "map" .) .group }}
          group: {{ .group | quote }}
          {{- end }}
          {{- if and (kindIs "map" .) .kind }}
          kind: {{ .kind | quote }}
          {{- end }}
        {{- end }}
    {{- end }}
{{- end }}
