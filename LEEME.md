# Flycopter CC-AIA · cómo dejarlo andando

Esta carpeta es la página completa. No depende de Claude ni de ninguna licencia:
son archivos tuyos, y los datos quedan en tu proyecto de Supabase.

| Archivo | Qué es |
|---|---|
| `index.html` | La página: entrada, calendario, verano, reportes y datos |
| `config.js` | Los dos datos que conectan la página con tu Supabase (hay que llenarlo) |
| `supabase.js` | La librería de Supabase (código abierto, licencia MIT), incluida para no depender de otro sitio |
| `cc-aia.jpg` | La foto de portada |
| `supabase.sql` | El texto que prepara la base de datos (se usa una sola vez) |

Todo se hace desde el navegador. No hace falta instalar nada.

---

## Paso 1 · Preparar Supabase (10 minutos)

1. Entra a **supabase.com/dashboard** con tu cuenta y crea un proyecto nuevo.
   Nombre: `flycopter`. Región: la más cercana (São Paulo). Guarda la contraseña
   de base de datos que te pide; no se usa en la página, pero es tuya.
2. En el menú de la izquierda abre **SQL Editor**. Abre el archivo `supabase.sql`
   con cualquier editor de texto, copia todo, pégalo y aprieta **Run**.
   Tiene que decir que terminó sin errores. Eso crea las tablas, las reglas de
   acceso y el espacio para las fotos.
3. Cierra el registro abierto, para que nadie pueda crearse un usuario solo:
   en **Authentication**, en la configuración de inicio de sesión
   (Sign In / Providers), apaga **Allow new users to sign up**.
4. Crea los 8 usuarios: **Authentication → Users → Add user → Create new user**.
   Para cada socio pon su correo y una contraseña inicial, y deja marcado
   **Auto Confirm User**. Anota las contraseñas para mandárselas.
5. Copia los dos datos de conexión: aprieta **Connect** arriba (o entra a
   **Settings → API Keys**) y copia:
   - la **dirección del proyecto** (`https://xxxxxxxx.supabase.co`)
   - la **clave pública**, que empieza con `sb_publishable_`

   Nunca uses la clave secreta (`sb_secret_` o `service_role`) en la página.

## Paso 2 · Llenar `config.js`

Abre `config.js` con un editor de texto y reemplaza los dos textos `PEGA_AQUI…`
por la dirección y la clave del paso anterior. Guarda.

La clave pública puede quedar a la vista: lo que protege los datos es el inicio
de sesión y las reglas que instaló `supabase.sql`. Sin usuario y contraseña la
base no entrega nada.

## Paso 3 · Subirlo a GitHub para tener el link

1. En **github.com** crea un repositorio nuevo. Nombre: `flycopter`.
   Visibilidad: **Public** (en el plan gratis, GitHub Pages solo funciona con
   repositorios públicos).
2. En el repositorio: **Add file → Upload files**, arrastra los archivos de esta
   carpeta y aprieta **Commit changes**.
3. Ve a **Settings → Pages**. En "Build and deployment" elige
   **Deploy from a branch**, rama **main**, carpeta **/ (root)** y guarda.
4. En uno o dos minutos la página queda en
   `https://TU_USUARIO.github.io/flycopter/`. Ese es el link.

Ojo con lo público: en GitHub cualquiera puede ver el código y la foto de
portada. Las reservas, los reportes y las fotos de los reportes **no** están
ahí: viven en Supabase y solo se ven con sesión iniciada.

Si prefieres que el código no sea público, la misma carpeta se puede subir tal
cual a Cloudflare Pages o Netlify, que publican sin repositorio público.

## Paso 4 · Probarlo tú primero

1. Abre el link y entra con tu correo y contraseña.
2. La primera vez te pide **elegir tu lugar** (uno de los 8) y escribir tu
   nombre. Eso define tu color en el calendario.
3. Haz una reserva, marca una semana de verano y sube un reporte con foto.
   Si algo falla, el mensaje en pantalla dice qué pasó.

## Paso 5 · Mandarlo por WhatsApp

Manda el link al grupo y, a cada socio por interno, su correo y su contraseña
inicial. Cada uno:

- entra una vez y queda adentro (la sesión se guarda en su teléfono);
- puede dejar que el navegador guarde la contraseña;
- la cambia en **Mi cuenta → Cambiar contraseña**;
- puede agregar la página a la pantalla de inicio (en el menú del navegador,
  "Agregar a pantalla de inicio") para abrirla como una app.

---

## Cómo funcionan los permisos

- Sin sesión iniciada no se ve nada.
- Todos los socios ven todas las reservas y reportes.
- Cada socio crea, cambia y borra **solo sus** reservas y su semana de verano.
- La **mantención** (helicóptero no disponible) la puede poner o quitar cualquier socio.
- Dos reservas no se pueden cruzar: lo impide la base de datos, aunque dos
  socios aprieten "Guardar" al mismo tiempo.
- Cualquier socio puede editar un reporte o marcarlo resuelto; solo quien lo
  escribió puede borrarlo.

## Tareas de administrador (en el panel de Supabase)

- **Un socio olvidó su contraseña:** Authentication → Users → el usuario →
  cambiarle la contraseña y mandársela.
- **Cambia un socio:** borra el usuario antiguo en Authentication → Users (su
  lugar queda libre solo) y crea el nuevo. Sus reservas antiguas quedan en ese lugar.
- **Alguien eligió mal su lugar:** Table Editor → tabla `socios` → borra el
  contenido de `user_id` en esa fila. Al volver a entrar elige de nuevo.
- **Respaldo:** Table Editor → cada tabla → exportar a CSV de vez en cuando.
- **Pausa del plan gratis:** si nadie entra en una semana, Supabase pausa el
  proyecto. Los datos no se pierden; se reactiva con un botón en el panel.
  El plan de pago no tiene esa pausa.

## Para cambiar la página más adelante

Edita `index.html` y vuelve a subirlo a GitHub (Add file → Upload files, mismo
nombre). El link no cambia y los datos no se tocan.

## Qué se probó y qué no

Se probó el recorrido completo (entrar, elegir lugar, reservar, cruce de
horarios, reservas ajenas en solo lectura, mantención, semana de verano,
reporte con foto, marcar resuelto, cambiar nombre y contraseña) contra una base
Postgres local con este mismo `supabase.sql` y un Supabase simulado.

No se probó contra un proyecto real de Supabase ni publicado en GitHub Pages:
esa primera prueba es el paso 4.
