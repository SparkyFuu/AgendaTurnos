# AgendaTurnos

Portal estático de demostración con cuatro especialidades y doce horas simuladas. Al elegir un horario se actualiza el resumen de la solicitud. No se ingresan datos de pacientes, no se envían solicitudes y no hay una base de datos.

## Ejecución local

Utiliza Git, Docker Desktop iniciado con Compose v2 o superior, Bash, curl y un navegador. Deja libre el puerto 8080 y comprueba que no exista otro contenedor llamado agendaturnos-web.

```bash
git clone https://github.com/SparkyFuu/AgendaTurnos.git
cd AgendaTurnos
docker compose build
docker compose up -d
docker compose ps
```

Para tomar las tres mediciones sin interferencias, ejecuta el siguiente comando antes de abrir el portal. Tarda unos 20 segundos.

```bash
bash scripts/medir.sh
```

El script toma una muestra inicial de Docker, comprueba 25 respuestas de la portada, vuelve a medir, espera 15 segundos sin hacer consultas y registra la última muestra. Luego comprueba las dos rutas válidas y provoca un único 404 en /inexistente-s8.html. En los logs se distinguen el lote S8-carga y los controles S8-rutas.

Abre [AgendaTurnos](http://localhost:8080/) y [la página de verificación](http://localhost:8080/verificacion.html). La segunda debe mostrar AGENDATURNOS_OK. Al abrir la portada, el navegador consulta la verificación para mostrar el estado del servicio.

```bash
curl -i http://localhost:8080/verificacion.html
bash scripts/probar.sh
docker logs agendaturnos-web
docker stats --no-stream agendaturnos-web
docker compose down
```

El puerto se enlaza solo con la interfaz local. Si el servicio no inicia, revisa el puerto y el nombre del contenedor antes de repetir la prueba. Para repetir las mediciones desde cero, levanta de nuevo el servicio después de ejecutar el último comando.

## Flujo de integración y despliegue

El [workflow comentado](.github/workflows/ci-cd.yml) se ejecuta con propuestas hacia main y con cambios incorporados en main.

1. **build** valida Compose, construye una imagen de Nginx etiquetada con el SHA, prueba su configuración y guarda la imagen como artefacto.
2. **test** carga esa imagen en otro runner. Revisa el estado HTTP y compara los archivos publicados con los del commit. Exige contenido identificable del portal y el marcador de verificación.
3. **deploy** solo se ejecuta en un push a main si las pruebas pasan. Inicia la misma imagen con Compose, comprueba el servicio, registra las mediciones, obtiene una captura del portal y retira los contenedores y la red. El entorno de desarrollo termina al concluir el job.

El historial y el detalle de cada paso están en [GitHub Actions](https://github.com/SparkyFuu/AgendaTurnos/actions). Las mediciones del runner pertenecen a esa ejecución y se analizan por separado de las del equipo personal.
