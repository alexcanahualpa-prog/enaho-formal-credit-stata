# Verificación de la reconstrucción

## Protocolo

Se reconstruyó de manera independiente la receta a partir de los cuatro archivos originales, sin utilizar la base histórica para seleccionar observaciones en la reconstrucción final. Posteriormente se comparó la matriz reconstruida con el archivo de referencia por identificador y año. La comparación fue exacta en las 217.800 celdas (4.950 filas × 44 columnas), incluidos valores faltantes, cadenas, códigos, covariables y montos.

El archivo de construcción Stata implementa la misma receta y contiene comprobaciones de integridad y conteos. El 18 de diciembre de 2026 se ejecutó el flujo integral con master.do en Stata/MP 17.0 en el equipo del autor del código. El log de ejecución termina con el cierre normal del registro y no contiene códigos de error de Stata. La BASE.dta generada por Stata se comparó posteriormente con la base histórica por id_persona y anio: las 217.800 celdas coinciden exactamente, sin utilizar tolerancia numérica. También se revisaron los resultados agregados del log. No se distribuyen las dos bases ni el log. Quien conserve la base histórica puede repetir la comparación localmente con code/02_verify.do, que utiliza una tolerancia numérica de 1e-10 relativa/escalada para diferencias inocuas de redondeo binario. El código de análisis original se preservó; solo se modificó la ruta por defecto a la base reconstruida y los comentarios iniciales.

## Conteos de referencia

| Etapa | Personas/registros |
|---|---:|
| Módulos 200/500 enlazados en 2024 | 85.992 |
| Módulos 200/500 enlazados en 2025 | 84.853 |
| Coincidencias longitudinales con clave de vivienda y p201p | 21.430 |
| Código de persona previo confirmado | 21.300 |
| No persona nueva | 21.292 |
| Sexo consistente | 21.288 |
| Diferencia de edad 0–2 | 20.830 |
| Edad 18–98 en ambos años | 18.733 |
| Independiente o empleador en ambos años | 5.198 |
| Ocupación principal no agropecuaria en ambos años | 2.475 |
| Ganancia con imputaciones positiva y código de préstamo válido | 2.475 |
| Dos registros por persona | 4.950 |
| Ganancias sin imputación en ambas rondas | 2.317 |
| Muestra descriptiva sin préstamo reportado en 2024 | 1.907 |
| Muestra ajustada con covariables completas | 1.903 |

Muestra de estimación: 180 tratados y 1.723 controles; 1.017 conglomerados de 2025. La diferencia entre la muestra descriptiva y ajustada corresponde a cuatro controles sin valor de educación.

## Estimaciones comprobadas independientemente

Coeficientes y errores estándar agrupados reconstruidos para los MCO y DID (soles de 2025), coincidentes al redondeo de la versión histórica:

| Especificación | Coeficiente | EE |
|---|---:|---:|
| MCO simple | 322,94 | 131,52 |
| MCO con ganancia inicial | 156,93 | 96,37 |
| MCO completo | 94,42 | 94,27 |
| DID simple | −5,16 | 92,49 |
| DID con covariables | 9,41 | 98,38 |
| DID con covariables y ganancia inicial | 94,42 | 94,27 |

Con el logit y los mismos métodos de emparejamiento, se recuperaron los estimadores puntuales históricos:

| Método | Controles únicos | PSM | PSM-DID |
|---|---:|---:|---:|
| Vecino 1 | 163 | 202,59 | 173,08 |
| Vecino 2 | 306 | 218,09 | 200,70 |
| Radio de 0,01 | 1.688 | 165,60 | 37,67 |
| Kernel Epanechnikov, ancho 0,06 | 1.722 | 200,11 | 18,69 |

El log de Stata confirma la ejecución completa del análisis y los estimadores puntuales anteriores. Los errores estándar de matching registrados en esa ejecución son:

| Método | EE aproximado PSM | EE aproximado PSM-DID |
|---|---:|---:|
| Vecino 1 | 161,030 | 135,155 |
| Vecino 2 | 146,349 | 115,614 |
| Radio de 0,01 | 131,398 | 94,112 |
| Kernel Epanechnikov, ancho 0,06 | 130,387 | 92,574 |

Estos errores estándar son los reportados por psmatch2 en el log local; no fueron replicados independientemente ni se consideran una corrección por incertidumbre del puntaje estimado o dependencia intraclúster. Tampoco se verificaron de forma independiente las pruebas de balance ni la apariencia de los gráficos. La coincidencia de resultados computacionales no valida los supuestos causales.
