variable "aws_profile" {
  description = "使う AWS CLI のプロファイル"
  type        = string
  default     = "mizuno"
}

variable "region" {
  description = "AWS のリージョン"
  type        = string
  default     = "ap-northeast-1"
}

variable "name" {
  description = "Lightsail の各リソースの名前に使う"
  type        = string
  default     = "mizkiyi-mcp"
}

variable "bundle_id" {
  description = "Lightsail のプラン。micro_3_0 はメモリ 1GB（足りなければ small_3_0 = 2GB）"
  type        = string
  default     = "micro_3_0"
}

variable "route53_zone_name" {
  description = "DNS を管理している Route 53 のホストゾーン"
  type        = string
  default     = "mizkiyi.com"
}

variable "hostname" {
  description = "公開する名前（config/deploy.yml の proxy.host と合わせる）"
  type        = string
  default     = "mcp.mizkiyi.com"
}

variable "ssh_public_key_path" {
  description = "Lightsail に登録する SSH 公開鍵（Lightsail に登録できるのは RSA 鍵）"
  type        = string
  default     = "~/.ssh/mizkiyi_mcp_lightsail.pub"
}
