# Construcción de la muestra y variables

El objetivo de la reconstrucción es conservar exactamente las decisiones de la base histórica, no redefinir la población ni corregir retrospectivamente sus supuestos.

## Enlace longitudinal

1. Construir tamaño del hogar, menores de 18 y adultos de 60 o más en 2024 usando el módulo 200 completo, contando exclusivamente las personas con p204 = 1. No es un conteo de residentes habituales bajo una definición diferente: esa alternativa no reproduce las covariables originales.
2. Enlazar módulos 200 y 500 de cada año mediante conglome, vivienda, hogar y codperso. Conservar exclusivamente coincidencias 1:1.
3. Enlazar años por conglome, vivienda y p201p. Exigir p215 de 2025 igual al código de persona de 2024; p216 de 2025 = 0 (no nueva); mismo sexo y diferencia de edad 0, 1 o 2 años. No enlazar solo por hogar y codperso, pues ambos códigos pueden cambiar.
4. Edad entre 18 y 98 años en ambas rondas; p507 en {1,2} (empleador o independiente); actividad principal no agropecuaria (CIIU Rev. 4, código de cuatro cifras >= 500, sin códigos faltantes); monto i530a positivo y crédito válido (0/9) en ambas rondas.
5. Ordenar por p201p para asignar un identificador longitudinal secuencial. El código de seguimiento p201p no se almacena en la base reconstruida. Los identificadores geográficos y de persona se conservan localmente para reproducir los errores agrupados y verificar los enlaces.

## Variables

- Préstamo: p558e1_9 = 9 si reporta préstamo en la institución financiera; 0 significa no reportarlo. El grupo tratado contiene a quienes reportan 0 en 2024 y 9 en 2025; el control continúa con 0; el tratamiento es faltante si reportó préstamo en 2024.
- Ganancia de ocupación principal: d530a/12 en precios del año, sin imputación; i530a/12 en la versión con imputación. La fila de cada año contiene sus propios valores y las dos filas guardan también la ganancia inicial.
- Precios de 2025: utilizar el cociente entre promedios anuales de los índices nacionales de precios al consumidor. INEI, informe técnico de enero de 2026, cuadro 4 (sumas de los 12 índices: 1365,2992 en 2024 y 1385,4155 en 2025). Factor histórico de precisión completa: 1,0147339865137253. El cociente de sumas literales difiere en el último bit de coma flotante; se mantiene la constante histórica. [Fuente oficial](https://www.inei.gob.pe/media/MenuRecursivo/boletines/informe-de-precios-enero-2026.pdf).
- Indicador de imputación: d530a faltante, con i530a disponible. La base conserva ambos tipos. La muestra principal exige d530a observado en ambas rondas y ausencia de reporte de préstamo en 2024.
- Educación: p301a en 2024, incorporada al módulo 500; los valores faltantes se representan como 99 en p301a_2024 y faltantes en educ_2024. Agrupación: 1 (códigos 1–4 y 12), 2 (5–6), 3 (7–8), 4 (9–11).
- Actividad: división CIIU (parte entera de código/100): manufactura 10–33; construcción 41–43; comercio 45–47; transporte 49–53; alojamiento y comidas 55–56; otras no agropecuarias en el resto.
- Muestra ajustada: exige covariables iniciales y ganancia inicial completas en la muestra principal; cuatro controles sin educación quedan excluidos.

## Alcance de la inferencia

El análisis no incorpora ponderadores ENAHO ni estima un parámetro de población a partir del diseño muestral complejo. Agrupa errores de MCO/DID por conglomerado de 2025, pero los errores de psmatch2 son aproximados y suponen observaciones independientes y un puntaje tratado como fijo. No es una validación de la inferencia de matching.

Solo hay una ronda previa; no es posible evaluar tendencias paralelas anteriores. La transición a reportar préstamo no revela fecha de desembolso ni identifica exogeneidad. Condicionar a la ocupación y actividad en ambos años también puede seleccionar en variables posteriores. Los resultados deben leerse como asociaciones y contrastes descriptivos sujetos a los supuestos de identificación, no como evidencia de que el crédito no tenga efectos en la población peruana.
