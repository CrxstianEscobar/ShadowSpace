-- Shadow Space: cuatro clips de demostración para probar el feed.
-- Ejecutar una sola vez en Supabase > SQL Editor.
-- Son creatividades de muestra alojadas en el bucket público de Google;
-- no representan campañas contratadas ni ingresos publicitarios reales.

insert into public.tasks (title, description, video_url, reward, active)
select v.title, v.description, v.video_url, 2.00, true
from (values
  (
    '[DEMO] For Bigger Blazes',
    'Clip de prueba para revisar el reproductor vertical y el flujo de tareas. Campaña de demostración.',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4'
  ),
  (
    '[DEMO] For Bigger Escapes',
    'Clip de prueba para revisar la reproducción y el envío de actividad. Campaña de demostración.',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4'
  ),
  (
    '[DEMO] For Bigger Fun',
    'Clip de prueba para revisar la interfaz de Shadow Clips. Campaña de demostración.',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4'
  ),
  (
    '[DEMO] For Bigger Joyrides',
    'Clip de prueba para revisar la interfaz y el estado de las tareas. Campaña de demostración.',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4'
  )
) as v(title, description, video_url)
where not exists (
  select 1 from public.tasks t where t.video_url = v.video_url
);
