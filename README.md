# Shadow Space

Frontend estático para GitHub Pages + Supabase Auth/Postgres.

## Configuración

1. En Supabase, ejecuta `supabase/schema.sql` desde SQL Editor.
2. En `index.html`, reemplaza `PEGA_AQUI_TU_SB_PUBLISHABLE_KEY` por la publishable key del proyecto.
3. Configura `WHATSAPP_NUMBER` con tu número internacional, solo dígitos.
4. En Authentication → URL Configuration configura Site URL y Redirect URLs con la URL publicada de GitHub Pages.
5. En Authentication → Email deja activada la confirmación de correo. Para producción configura SMTP propio y límites antiabuso.
6. En GitHub: Settings → Pages → Deploy from a branch → main → /(root).

## Crear el primer administrador

Después de registrar y confirmar tu propia cuenta, copia tu UUID desde Supabase Authentication → Users y ejecuta:

```sql
update public.profiles set role = 'admin' where id = 'TU-UUID';
```

Nunca asignes el rol admin desde el navegador. No publiques claves secretas ni service_role.

## Límites actuales

- La web ya usa Supabase Auth; no guarda contraseñas en localStorage.
- El panel de usuario muestra tareas publicadas, saldo derivado de movimientos y solicitudes.
- La aprobación administrativa de pagos, la validación real de visualizaciones/likes y la contabilización de recompensas requieren flujos backend/RPC adicionales antes de operar con dinero real.
- No se promete rentabilidad ni se presenta un pago de activación como capital del usuario.
- Los videos solo deben ser campañas autorizadas y financiadas. No se puede verificar un like auténtico desde un reproductor HTML.
