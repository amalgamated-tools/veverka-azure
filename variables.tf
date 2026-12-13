variable "vm_names" {
  description = "Names for the VMs"
  type        = list(string)
  default     = ["VAZURE1", "VAZURE2", "VAZURE3"]
}

variable "vm_size" {
  description = "Default Azure VM size, for VMs not listed in vm_sizes"
  type        = string
  default     = "Standard_B2als_v2" # 2 vCPU, 4 GB, ~$27/mo
}

variable "vm_sizes" {
  description = "Per-VM size overrides, keyed by VM name"
  type        = map(string)
  default = {
    # K3s server: control plane needs the extra memory. 2 vCPU, 8 GB, ~$55/mo
    VAZURE1 = "Standard_B2as_v2"
  }
}

variable "location" {
  description = "Azure region (East US is cheapest)"
  type        = string
  default     = "East US"
}

variable "ssh_public_key" {
  description = "SSH public key content (from 1Password). MUST be RSA key (Azure does not support ed25519)"
  type        = string
  sensitive   = true

  validation {
    condition     = startswith(var.ssh_public_key, "ssh-rsa ")
    error_message = "SSH key must be RSA format (starts with 'ssh-rsa'). Azure does not support ed25519 keys."
  }
}

variable "tailscale_auth_key" {
  description = "Tailscale auth key for automatic node registration"
  type        = string
  sensitive   = true
  default     = ""
}

variable "cloudflare_tunnel_token" {
  description = "Cloudflare Tunnel token for cloudflared"
  type        = string
  sensitive   = true
  default     = ""
}

variable "k3s_server_name" {
  description = "K3s server (control plane) VM name (typically VAZURE1)"
  type        = string
  default     = "VAZURE1"
}

variable "k3s_token" {
  description = "K3s cluster token (generated after first server starts)"
  type        = string
  sensitive   = true
  default     = ""
}
