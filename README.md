# Railway Ubuntu SSH VPS + Web Manager + WebSocket

Projek ini menjalankan OpenSSH pada port dalaman 22 dan Web Manager dan WebSocket bridge pada port dalaman `WEB_PORT` (lalai 8080). Port ini sengaja tidak menggunakan variable `PORT` automatik Railway kerana ia boleh bertembung dengan SSH port 22.

## Penting: keselamatan dahulu

Jangan deploy dengan kata laluan lalai `kopi/kapal`. Tetapkan semua variable berikut di Railway → Service → Variables dengan nilai rawak yang kuat:

- `SSH_USERNAME` — nama pengguna SSH utama
- `SSH_PASSWORD` — kata laluan SSH utama
- `ROOT_PASSWORD` — kata laluan root
- `ADMIN_USER` — nama pengguna Web Manager
- `ADMIN_PASS` — kata laluan Web Manager

Akses Web Manager dilindungi HTTP Basic Auth. SSH juga memerlukan pengesahan akaun SSH.

## Deploy ke Railway

1. Extract ZIP dan upload keseluruhan kandungan folder `railvps-main` ke GitHub.
2. Di Railway, kemas kini service sedia ada daripada GitHub repository tersebut (tidak perlu buat projek baharu).
3. Pastikan Railway menggunakan Dockerfile di root repository.
4. Tetapkan variables keselamatan di atas.
5. Deploy.
6. Dalam Settings → Networking, Generate Domain untuk Web Manager.

## Port aplikasi\n\nBiarkan `WEB_PORT` kosong untuk menggunakan 8080. Pastikan domain HTTP Railway menghala ke port 8080. Jangan tetapkan `WEB_PORT=22`. TCP Proxy SSH kekal menghala ke port dalaman 22.\n\n## Web Manager

Buka domain HTTPS Railway yang dijana. Login menggunakan `ADMIN_USER` dan `ADMIN_PASS`.
Fungsi pengurusan akaun SSH sedia ada dikekalkan.

## SSH biasa

Di Railway → Settings → Networking, tambah TCP Proxy ke port dalaman `22`.
Gunakan domain dan port TCP Proxy yang Railway berikan:

```bash
ssh USERNAME@TCP_PROXY_HOST -p TCP_PROXY_PORT
```

## SSH melalui WebSocket (HTTP Injector)

WebSocket bridge disediakan dalam `webui/server.js` pada path berikut dan meneruskan trafik byte ke `127.0.0.1:22`. Skrip startup kini menyediakan akaun, mengesahkan konfigurasi `sshd`, menunggu port 22 sedia, kemudian memulakan Web Manager.

- `/ws`
- `/websocket`
- `/ssh`

Contoh tetapan menggunakan domain Railway:

- Host: domain Railway anda
- Port TLS/WSS: `443`
- SNI: domain Railway anda
- Path: `/ws`
- TLS: ON

Untuk WS tanpa TLS, cuba port `80`, path `/ws`, TLS OFF hanya jika domain/proxy Railway anda menerima HTTP Upgrade tanpa redirect. Jika tidak, gunakan WSS pada port `443`. Railway biasanya mengurus TLS pada edge; aplikasi tidak membuka port awam 80 atau 443 secara terus.

**Nota penting:** Railway public domain biasanya menggunakan HTTPS/TLS termination dan meneruskan HTTP/WebSocket ke port aplikasi `PORT`. Oleh itu WSS awam menggunakan port 443 pada domain Railway, bukannya aplikasi mendengar terus pada 443. TCP Proxy port 22 kekal berasingan untuk SSH biasa.

## Had

- Port WebSocket `/ws` ialah jambatan terus ke SSH dalaman. Perlindungan login berlaku pada SSH itu sendiri.
- Port awam, TCP Proxy, domain dan polisi trafik bergantung pada tetapan serta pelan Railway.
- Jangan gunakan konfigurasi ini untuk mengakses rangkaian atau akaun yang bukan milik anda atau tanpa kebenaran.
