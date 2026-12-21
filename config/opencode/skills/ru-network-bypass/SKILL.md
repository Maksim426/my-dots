---
name: RU Network Bypass
description: Обход блокировок в РФ (TSPU/DPI): DNS (DoH/DoT), VPN-варианты, проверка доступности. Загружать при задачах про DNS, VPN, прокси, блокировки, v2ray, Amnezia, Tor.
---

# RU Network Bypass (эта машина, Россия)

## Реальность
- Основное ограничение в РФ 2026 — DPI (TSPU) на уровне провайдера. Чистый DNS обходит только DNS-блокировки.
- Работают протоколы с обфускацией: **AmneziaWG**, **VLESS+Reality**, Shadowsocks-2022, Tor bridges (Snowflake/obfs4).
- Обычный WireGuard/OpenVPN и большинство бесплатных VPN-сайтов блокируются.

## Что установлено на машине
- Клиент **AmneziaVPN** (нативно, `~/.config/AmneziaVPN.ORG`) — умеет AmneziaWG.
- **v2rayN** (`~/.local/share/v2rayN`, `~/v2rayN`) + ядро `v2ray`.
- `amneziawg-tools` (`awg`, `awg-quick` есть; модуля ядра `amneziawg` НЕТ).
- Точка DNS: `resolv.conf` → роутер `192.168.1.1`; `systemd-resolved` активен.
- Для ИИ-сайтов используется сторонний MagicDNS (закладки в Firefox) — не ломать его при смене DNS.

## Как проверять доступность
```sh
for h in 1.1.1.1 9.9.9.9 94.140.14.14; do timeout 2 bash -c "</dev/tcp/$h/853" 2>/dev/null && echo "$h DoT ok" || echo "$h blocked"; done
curl -m 4 -s -o /dev/null -w "%{http_code}" "https://cloudflare-dns.com/dns-query?dns=AAABAAABAAAAAAAAA3d3dwdleGFtcGxlA2NvbQAAAQAB"
```
Проверено: DoT/DoH до Cloudflare/Google/Quad9 доступны; `protonvpn.com` — connection reset (заблокирован).

## Варианты
- **DNS**: локальный резолвер с DoH/DoT upstream (dnscrypt-proxy/AdGuard Home) + сплит для MagicDNS.
- **VPN**: нужен сервер вне РФ (VPS). Клиент + сервер AmneziaWG через GUI AmneziaVPN или вручную.
- **Бесплатно без карт**: Tor + Snowflake; бесплатные тарифы VPN-сервисов (часто блокируются).

## Правила
- Не запрашивать и не хранить пароли пользователя; для серверов просить временный root-пароль и потом менять на SSH-ключи.
- Изменения сети делать обратимыми (бэкап resolv.conf/конфигов, NetworkManager, а не правка вручную).
