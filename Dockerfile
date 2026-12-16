FROM nginx:1.30-alpine
# Nginx sirve los archivos del portal desde su directorio público.
COPY site/ /usr/share/nginx/html/
EXPOSE 80
