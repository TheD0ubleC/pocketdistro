# Pocket Distro 1.0.4 — App Store texts (draft, not published)

Shown to the user before anything goes to App Store Connect; submitted only on their go.

## What's New

### en-US
Faster, and more programs run:
• Keep working elsewhere: on iOS 26 a command keeps running when you leave the app, with its progress on the Lock Screen and in the Dynamic Island (Settings)
• apt is up to six times faster: installing a package takes seconds, not a minute; apt update a third faster
• Arch Linux ARM sets itself up in seconds instead of minutes, and pacman is faster
• Node.js, npm, Bun, Java (javac and java), Go and Claude Code now run
• sudo and su work, process substitution in bash (<(…)) works, time shows the right numbers
• The Files app shows the location as Pocket Distro
• Paste key on the key bar, arrows repeat when held, optional Home/End and a two-row key bar (Settings)
• Now in Simplified and Traditional Chinese
• Many smaller fixes for compatibility with Linux

### tr
Daha hızlı, daha çok program çalışıyor:
• Başka işine dön: iOS 26'da uygulamadan çıksan da komut çalışmaya devam eder; ilerlemesi kilit ekranında ve Dynamic Island'da görünür (Ayarlar)
• apt altı kata kadar hızlı: paket kurmak bir dakika değil birkaç saniye sürüyor; apt update üçte bir daha hızlı
• Arch Linux ARM kurulumu dakikalar yerine saniyeler sürüyor, pacman da hızlandı
• Node.js, npm, Bun, Java (javac ve java), Go ve Claude Code artık çalışıyor
• sudo ve su çalışıyor, bash'te süreç yerine koyma (<(…)) çalışıyor, time doğru sayıları gösteriyor
• Dosyalar uygulamasında konum Pocket Distro adıyla görünüyor
• Tuş çubuğunda Yapıştır tuşu, basılı tutulan ok tuşları tekrar ediyor, isteğe bağlı Home/End ve iki satırlı tuş çubuğu (Ayarlar)
• Artık Basitleştirilmiş ve Geleneksel Çince
• Linux uyumluluğu için birçok küçük düzeltme

### es-MX
Más rápido, y funcionan más programas:
• Sigue con lo tuyo: en iOS 26 un comando sigue ejecutándose cuando sales de la app, con su progreso en la pantalla bloqueada y en la Dynamic Island (Ajustes)
• apt es hasta seis veces más rápido: instalar un paquete toma segundos, no un minuto; apt update, un tercio más rápido
• Arch Linux ARM se configura en segundos en vez de minutos, y pacman es más rápido
• Ahora funcionan Node.js, npm, Bun, Java (javac y java), Go y Claude Code
• sudo y su funcionan, la sustitución de procesos de bash (<(…)) funciona, time muestra los números correctos
• La app Archivos muestra la ubicación como Pocket Distro
• Tecla Pegar en la barra de teclas, las flechas se repiten al mantenerlas, Inicio/Fin opcionales y una barra de dos filas (Ajustes)
• Ahora en chino simplificado y tradicional
• Muchas correcciones menores de compatibilidad con Linux

### pt-BR
Mais rápido, e mais programas funcionam:
• Continue fazendo outras coisas: no iOS 26 um comando continua rodando quando você sai do app, com o progresso na tela bloqueada e na Dynamic Island (Ajustes)
• O apt ficou até seis vezes mais rápido: instalar um pacote leva segundos, não um minuto; apt update um terço mais rápido
• O Arch Linux ARM se configura em segundos em vez de minutos, e o pacman ficou mais rápido
• Agora funcionam Node.js, npm, Bun, Java (javac e java), Go e Claude Code
• sudo e su funcionam, a substituição de processos do bash (<(…)) funciona, o time mostra os números certos
• O app Arquivos mostra o local como Pocket Distro
• Tecla Colar na barra de teclas, as setas se repetem ao segurar, Home/End opcionais e uma barra em duas linhas (Ajustes)
• Agora em chinês simplificado e tradicional
• Muitas correções menores de compatibilidade com o Linux

### de-DE
Schneller, und mehr Programme laufen:
• Mach woanders weiter: Unter iOS 26 läuft ein Befehl weiter, wenn du die App verlässt, mit dem Fortschritt auf dem Sperrbildschirm und in der Dynamic Island (Einstellungen)
• apt ist bis zu sechsmal schneller: Ein Paket zu installieren dauert Sekunden statt einer Minute; apt update ist ein Drittel schneller
• Arch Linux ARM richtet sich in Sekunden statt Minuten ein, und pacman ist schneller
• Node.js, npm, Bun, Java (javac und java), Go und Claude Code laufen jetzt
• sudo und su funktionieren, Prozesssubstitution in bash (<(…)) funktioniert, time zeigt die richtigen Zahlen
• Die Dateien-App zeigt den Ort als Pocket Distro
• Einfügen-Taste in der Tastenleiste, Pfeiltasten wiederholen beim Halten, optional Pos1/Ende und eine zweizeilige Leiste (Einstellungen)
• Jetzt auf Chinesisch, vereinfacht und traditionell
• Viele kleinere Korrekturen für die Linux-Kompatibilität

## Sources for the numbers (phone, 1.0.3 → 1.0.4 TestFlight)

- `apt install tree`: ~52 s → 8.7 s (smoke-1.0.4, 4.12). "Up to six times".
- First `apt update`: 52.9 → 35.5 s (CI; phone 20.6 s on an update with a warm cache).
- Arch first setup: 227 → 15.5 s (CI).
- Programs: tests/linux/run_programs.sh upstream, 15 of 15 (CI, 5.12).
- Background continuation: iOS 26 only, interpreter tabs (not the accelerated engine). Not yet tried on a phone; the line stays out if it does not work there.
