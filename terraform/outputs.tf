output "public_ip" {
  description = "サーバーの固定 IP（config/deploy.yml がこの値を読む）"
  value       = aws_lightsail_static_ip.app.ip_address
}

output "mcp_url" {
  description = "MCP サーバーの URL（ChatGPT や Claude に登録する）"
  value       = "https://${var.hostname}/mcp"
}

output "ssh_command" {
  description = "サーバーに SSH で入るコマンド"
  value       = "ssh -i ${trimsuffix(var.ssh_public_key_path, ".pub")} ubuntu@${aws_lightsail_static_ip.app.ip_address}"
}
