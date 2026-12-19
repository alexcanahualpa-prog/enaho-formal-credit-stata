# Datos originales

Descarga los módulos 200 (Características de los miembros del hogar) y 500 (Empleo e ingresos) de la Encuesta Nacional de Hogares, años 2024 y 2025, en formato Stata, desde el [sistema oficial de Microdatos del INEI](https://proyectos.inei.gob.pe/microdatos/).

En la instantánea utilizada, los archivos ZIP originales se identifican así:

| Año | Módulo | Descarga |
|---|---|---|
| 2024 | 200 | 966-Modulo02.zip |
| 2024 | 500 | 966-Modulo05.zip |
| 2025 | 200 | 1031-Modulo02.zip |
| 2025 | 500 | 1031-Modulo05.zip |

Descomprímelos dentro de `data/raw/`. El código espera exactamente estas rutas:

```text
data/raw/
  966-Modulo02/enaho01-2024-200.dta
  966-Modulo05/enaho01a-2024-500.dta
  1031-Modulo02/enaho01-2025-200.dta
  1031-Modulo05/enaho01a-2025-500.dta
```

Los cuestionarios, diccionarios y demás archivos que contienen los ZIP pueden permanecer localmente; el do-file solo lee los cuatro DTA. No necesitas el módulo 300: el dato educativo `p301a` se encuentra incorporado en el módulo 500.

El manifiesto de procedencia permite verificar que se utiliza exactamente la misma instantánea. Si el INEI revisa las bases, pueden cambiar los hashes y conteos. El do-file se detendrá ante diferencias respecto de los conteos esperados; no elimines las comprobaciones sin documentar y examinar el cambio.

Para mantener privada la información de personas y hogares de ENAHO, no incluyas los ZIP, sus archivos descomprimidos, la base analítica generada, la base de referencia o los logs en el repositorio público.
