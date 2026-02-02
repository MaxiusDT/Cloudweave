{{- define "validate.metallb" -}}
{{- if not .Values.metallb.ipAddressPool.addresses }}
{{- fail "metallb.ipAddressPool.addresses is required but not set." }}
{{- end }}
{{- end }}
