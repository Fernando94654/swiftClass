# Imagen base con Node ya instalado
FROM node:20


# Carpeta de trabajo dentro del contenedor
WORKDIR /app


# Copiar dependencias
COPY package*.json ./


# Instalar dependencias (Express)
RUN npm install


# Copiar el resto del código
COPY . .


# Exponer puerto de la API
EXPOSE 3000


# Ejecutar la app
CMD ["node", "app.js"]
