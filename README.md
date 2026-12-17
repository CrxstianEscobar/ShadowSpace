# Shadow Space

Plataforma web de clips y recompensas con Supabase Auth y PostgreSQL.

## Publicación

1. En Supabase, ejecuta `supabase/schema.sql`.
2. Ejecuta `supabase/tasks.sql`.
3. Ejecuta `supabase/account_security.sql` para proteger retiros y habilitar la eliminación administrativa de cuentas secundarias.
4. En `index.html`, configura la URL y la publishable key de Supabase.
5. Configura `WHATSAPP_NUMBER` con el número internacional del soporte, solo dígitos.
6. En GitHub: Settings → Pages → Deploy from a branch → main → /(root).

## Autenticación de nuevos usuarios

- El registro solicita únicamente número peruano (+51) y contraseña numérica de 6 dígitos.
- En Supabase → Authentication → Providers, habilita Phone.
- Si quieres que el registro no requiera OTP por SMS, desactiva la confirmación de teléfono. Esto reduce la garantía de que el número pertenece a quien se registra; considera activar límites antiabuso y CAPTCHA.
- Configura la longitud mínima de contraseña de Supabase en 6. Una clave numérica de seis dígitos es débil y puede ser rechazada si el proyecto aplica requisitos de fortaleza más estrictos.
- Las cuentas antiguas de administración pueden seguir iniciando sesión con su correo y contraseña existentes.
- No se guarda la contraseña en el navegador ni en la tabla de perfiles.

## Perfil y retiros

El registro no solicita correo ni datos personales adicionales. Desde **Tú → Editar perfil**, cada usuario puede completar nombre, nombre de usuario y correo electrónico. Debe confirmar el correo desde el enlace enviado antes de solicitar un retiro.

La verificación de retiro se valida dos veces:
- En la interfaz, para orientar al usuario.
- En PostgreSQL, mediante el trigger de `supabase/account_security.sql`. No se puede omitir llamando directamente a la API.

## Administración

El primer administrador se asigna desde Supabase SQL Editor, usando el UUID real de la cuenta propietaria:

```sql
update public.profiles
set role = 'admin'
where id = 'TU-UUID';
```

En **Tú → Mi panel de administración**, el administrador puede suspender, activar y eliminar cuentas secundarias. La función `admin_delete_user(uuid)`:
- Requiere una sesión con rol admin.
- Impide eliminar la propia cuenta.
- Protege todas las cuentas con rol admin.
- Elimina el usuario de Supabase Auth y los datos dependientes mediante las relaciones `ON DELETE CASCADE`.

Ejecuta siempre `supabase/account_security.sql` antes de usar el botón de eliminación.

## Importante antes de producción

- Probar el registro telefónico con el proveedor Phone configurado en Supabase.
- La confirmación telefónica desactivada permite registro sin OTP, pero no prueba la titularidad del número.
- Seis dígitos numéricos ofrecen poca seguridad. Para cuentas con saldo, se recomienda una contraseña robusta o un segundo factor.
- La verificación de correo es obligatoria para retiros; mantén habilitada la confirmación de email en Supabase.
- La aprobación de pagos, la validación real de visualizaciones/likes y el procesamiento de retiros requieren controles backend adicionales antes de operar con dinero real.
- Nunca publiques claves secretas ni `service_role` en el frontend.
