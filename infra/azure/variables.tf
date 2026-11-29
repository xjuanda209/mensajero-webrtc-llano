variable "subscription_id" {
  description = "ID de la suscripción Azure for Students (az account show --query id -o tsv). Vacío = usar ARM_SUBSCRIPTION_ID"
  type        = string
  default     = null
}

variable "region" {
  description = "Región de Azure permitida para la suscripción de estudiante"
  type        = string
  default     = "eastus2"
}

variable "prefijo" {
  description = "Prefijo de los nombres de recursos"
  type        = string
  default     = "mensajero"
}

variable "etiqueta_dns" {
  description = "Nombre DNS público: <etiqueta>.<region>.cloudapp.azure.com (único en la región)"
  type        = string
  default     = "mensajero-llano"
}

variable "tamano_vm" {
  description = "Tamaño de la VM (2 vCPU, 4 GB)"
  type        = string
  default     = "Standard_B2als_v2"
}

variable "disco_gb" {
  description = "Tamaño del disco del sistema (aquí viven también los contenedores)"
  type        = number
  default     = 30
}

variable "usuario" {
  description = "Usuario administrador de la VM"
  type        = string
  default     = "jd"
}

variable "llave_ssh_publica" {
  description = "Ruta de tu llave pública SSH (créala con ssh-keygen -t ed25519)"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "mi_ip" {
  description = "IP pública desde la que administras (SSH y panel de Incus). Vacío = se detecta sola"
  type        = string
  default     = ""
}

variable "certificado_incus_ui" {
  description = "Ruta del incus-ui.crt que ya usas en el navegador; se registra en el Incus de Azure para entrar al panel con el mismo certificado. Vacío = registrarlo a mano después"
  type        = string
  default     = ""
}

variable "repositorio" {
  description = "Repositorio del proyecto que la VM clona y despliega"
  type        = string
  default     = "https://github.com/xjuanda209/mensajero-webrtc-llano.git"
}

variable "rama" {
  description = "Rama del repositorio"
  type        = string
  default     = "main"
}

variable "apagado_diario" {
  description = "Hora local (HHMM) en que la VM se apaga sola cada día para ahorrar crédito"
  type        = string
  default     = "2300"
}

variable "zona_horaria" {
  description = "Zona horaria del apagado automático (Colombia)"
  type        = string
  default     = "SA Pacific Standard Time"
}
