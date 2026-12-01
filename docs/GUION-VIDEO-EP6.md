# Guion del video — EP6

El video dura **8 minutos** y está construido desde la pauta de evaluación, no
desde el orden en que resulta cómodo contar las cosas. Cada tramo lleva el
indicador que persigue y su peso, y el tiempo asignado es proporcional a ese
peso.

Es el guion que narra `evidencia/entregables/pedidos360-ep6-kafka.mp4`, y
sirve también para presentar en vivo: cada tramo dice qué hay que tener en
pantalla.

---

## Cómo se repartió el tiempo

Los nueve indicadores de la pauta suman 100%. El reparto del tiempo sigue ese
peso, con dos excepciones deliberadas.

| Tramo | Indicador | Peso | Tiempo |
|---|---|---:|---:|
| Apertura | — | — | 0:15 |
| El sistema en la nube | *(instrucciones, no pauta)* | — | 0:40 |
| Arquitectura del clúster | 3 Zookeeper, 3 brokers con Compose | 10% | 0:45 |
| Los dos tópicos | 3 particiones y 3 réplicas | 10% | 0:45 |
| Diseño de los eventos | Estructura del mensaje | 6% | 0:28 |
| Flujo entre microservicios | Producción y consumo | 12% | 0:50 |
| Reacción en tiempo real | Respuesta a eventos nuevos | 12% | 0:50 |
| Administrar la plataforma | Particiones, réplicas, retención, grupos | 15% | 1:02 |
| Métricas y supervisión | Offsets, lag, distribución | 15% | 1:02 |
| Casos de uso de streaming | Por qué cada uno pide otra configuración | 15% | 1:02 |
| Kafka UI | La herramienta | 5% | 0:16 |
| Cierre | — | — | 0:18 |

**Las dos excepciones:**

*El sistema en la nube* no puntúa en la pauta, pero las instrucciones
específicas de la evaluación piden mostrar el API Manager funcionando, que
valide JWT, el tenant de IDaaS, el login por OAuth 2.0/OpenID Connect, el
despliegue activo, el clúster de dos nodos de RabbitMQ, las tres colas con sus
DLQ y los exchanges direct y topic. Son nueve elementos obligatorios sin peso
asignado. Se cubren en cuarenta segundos, comprimidos, porque ya se
demostraron en profundidad en la entrega anterior y aquí restarían tiempo a lo
que sí puntúa.

*Kafka UI* vale 5% pero no se le dedica un bloque propio salvo dieciséis
segundos: la pauta pide demostrar que con ella se administran brokers,
tópicos, particiones y mensajes, y eso se demuestra mejor usándola durante
todo el video que hablando de ella por separado.

---

## 0:00 — Apertura · 15 s

**En pantalla**: portada.

> Pedidos trescientos sesenta son seis microservicios en Spring Boot y un
> frontend en Angular, desplegados en Amazon Web Services. Por dentro conviven
> dos sistemas de mensajería con roles distintos: RabbitMQ para comandos y
> Kafka para eventos. Esta presentación se centra en Kafka.

---

## 0:15 — El sistema en la nube · 40 s

*Instrucciones específicas. Sin peso en la pauta, pero obligatorio.*

**En pantalla**: la aplicación desplegada, el login de Azure, la consola de
AWS con el API Gateway, y la consola de RabbitMQ con el clúster y las colas.

> Antes de entrar en Kafka, el contexto en treinta segundos.
>
> El frontend y los seis microservicios corren en la nube. El navegador no
> llama nunca al backend de forma directa: toda petición pasa por el API
> Manager, que es un API Gateway de Amazon con un autorizador JWT en el borde.
> Valida la firma, el emisor y la audiencia antes de dejar pasar nada, y
> rechaza con cuatrocientos uno lo que no cumpla.
>
> La identidad la provee Azure Entra como IDaaS. El inicio de sesión es
> OAuth dos punto cero con OpenID Connect, flujo Authorization Code con PKCE,
> y el token vuelve con los roles del usuario dentro.
>
> Y del lado de los comandos sigue estando RabbitMQ, con su clúster de dos
> nodos, sus tres colas, sus tres colas muertas y los exchanges direct y
> topic. Nada de eso cambió al incorporar Kafka, que es precisamente lo que
> había que lograr.

---

## 0:55 — Arquitectura del clúster · 45 s · **10%**

**En pantalla**: Kafka UI → pestaña **Brokers**.

> El clúster son tres nodos Zookeeper y tres brokers, levantados con Docker
> Compose. El número tres no es arbitrario en ninguno de los dos casos, y la
> razón es la misma: el quórum.
>
> Zookeeper elige líder por mayoría, y la mayoría de tres es dos. Con tres
> nodos el ensemble sobrevive a perder uno. Con dos nodos la mayoría también
> sería dos, así que perder uno lo dejaría sin quórum y el clúster se quedaría
> sin poder elegir controlador. Por eso los ensembles van siempre en número
> impar.
>
> Tres brokers es esa misma aritmética aplicada a los datos. Permiten
> replicación tres con mínimo de réplicas sincronizadas en dos, que es lo que
> deja seguir aceptando escrituras cuando se cae uno.
>
> En pantalla se ve el clúster real: tres brokers, ciento noventa y cinco
> réplicas de ciento noventa y cinco sincronizadas, y cero particiones sin
> replicar.

---

## 1:40 — Los dos tópicos · 45 s · **10%**

**En pantalla**: Kafka UI → **Topics**, y entrar en `orders.events` para ver
las particiones con su líder.

> Son dos tópicos, cada uno con tres particiones y tres réplicas.
>
> Las particiones fijan el paralelismo máximo: un grupo nunca va a tener más
> consumidores útiles que particiones tenga el tópico. Con tres, tres
> instancias del mismo servicio pueden repartirse el trabajo. Y como la clave
> de partición es el identificador del pedido, todos los eventos de un mismo
> pedido caen siempre en la misma partición y conservan su orden entre ellos.
>
> Las réplicas son disponibilidad. Cada partición vive en los tres brokers:
> uno lidera y los otros dos copian. Si cae el líder, otro toma el relevo sin
> pérdida de datos. Y con el mínimo de réplicas sincronizadas en dos, si
> quedaran menos de dos copias al día el tópico deja de aceptar escrituras. Es
> deliberado: prefiero rechazar un mensaje antes que aceptarlo con una sola
> copia y arriesgarme a perderlo.
>
> Fíjense en que el liderazgo está repartido: la partición cero la lidera un
> broker, la uno otro y la dos el tercero. Esa distribución no la configuramos,
> la hace Kafka sola al asignar las réplicas.

---

## 2:25 — Diseño de los eventos · 28 s · **6%**

**En pantalla**: Kafka UI → `orders.events` → **Messages**, con un mensaje
abierto.

> Cada evento va envuelto en un sobre: el tipo de evento, un identificador
> único del evento, la marca de tiempo, un identificador de traza, un
> identificador de correlación y el contenido.
>
> El identificador de correlación es el que permite seguir una sola acción del
> usuario por todo el sistema. Crear un pedido publica un evento en Kafka y
> tres comandos en RabbitMQ, y los cuatro llevan el mismo: en los registros se
> ve que vinieron de la misma acción.
>
> El contenido lleva el pedido, el cliente, quién hizo la acción, el estado
> anterior, el nuevo, el total y cuándo ocurrió. Que el estado anterior y el
> nuevo viajen en el mismo mensaje es lo que permite a un consumidor
> reconstruir la transición sin preguntarle nada a nadie. Eso es lo que los
> mantiene desacoplados.

---

## 2:53 — Flujo entre microservicios · 50 s · **12%**

**En pantalla**: crear un pedido en la aplicación, y volver a Kafka UI para
ver el mensaje aparecer.

> Acabo de crear un pedido. Veamos qué pasó por dentro.
>
> El microservicio de pedidos es el único que publica en el tópico de eventos
> de pedidos. Dos servicios lo consumen sin saber el uno del otro: auditoría
> persiste el registro de trazabilidad, y reportes mantiene una proyección con
> el estado de cada pedido.
>
> Ninguno de los dos le pregunta nada al microservicio de pedidos. Se
> alimentan solos del tópico. Si mañana necesitara un cuarto servicio que
> reaccione a los pedidos, lo conecto al mismo tópico y el de pedidos no cambia
> una línea. Eso es lo que resuelve el streaming aquí: agregar consumidores sin
> tocar al productor.
>
> Y hay un segundo salto. Auditoría no solo consume: republica cada evento en
> un segundo tópico, con forma de registro de trazabilidad, y reportes consume
> ese otro tópico para saber quién tocó cada pedido y desde dónde. Es una
> cadena de dos tramos, no un único salto.

---

## 3:43 — Reacción en tiempo real · 50 s · **12%**

**En pantalla**: la aplicación en **Auditoría** y en **Reportes**, con el
pedido recién creado ya reflejado. Después, cambiar el estado del pedido y
volver a mirar.

> Esto es lo que acaba de ocurrir, sin que nadie llamara a nadie.
>
> El pedido se creó hace unos segundos y en auditoría ya aparece su evento, con
> su identificador de correlación. En reportes, los indicadores ya lo cuentan.
> Son dos servicios distintos, cada uno con su propia base de datos,
> actualizándose solos a partir del flujo de eventos.
>
> Y si cambio el estado del pedido, ocurre otra vez: se publica un segundo
> evento, los dos consumidores lo recogen, y las dos pantallas cambian sin que
> yo haya recargado nada ni llamado a ningún servicio.
>
> Esa es la diferencia entre consultar y reaccionar. En un sistema de
> peticiones, reportes tendría que preguntarle a pedidos cada cierto tiempo si
> cambió algo. Aquí se entera en el momento, porque el cambio se le empuja.

---

## 4:33 — Administrar la plataforma · 62 s · **15%**

**En pantalla**: Kafka UI → un tópico → **Settings**, con `retention.ms`,
`cleanup.policy` y `min.insync.replicas` a la vista.

> La administración de Kafka son cuatro conceptos, y cada uno resuelve una
> necesidad distinta del sistema.
>
> **Particiones: rendimiento.** Definen cuánto paralelismo admite el tópico.
> Solo se pueden aumentar, nunca reducir, porque los mensajes ya repartidos no
> se podrían reubicar sin romper el orden por clave.
>
> **Réplicas: disponibilidad.** Cuántas copias existen y cuántas tienen que
> estar al día para seguir aceptando escrituras.
>
> **Retención: cuánto se guarda.** El tópico de eventos de pedidos guarda cinco
> días, porque es un historial de hechos. El de trazabilidad guarda veintiuno,
> porque la evidencia de auditoría tiene que durar más.
>
> **Política de limpieza: cómo se borra.** La política de borrado elimina por
> antigüedad. La de compactación elimina por clave, conservando el último
> mensaje de cada una. El tópico de trazabilidad usa las dos a la vez: conserva
> el último estado de cada pedido y además borra lo que pase de veintiún días.
>
> Todo esto se administra desde Kafka UI, y además lo expusimos como API en un
> microservicio administrador propio: crear tópicos, cambiar configuración en
> caliente, ampliar particiones e inspeccionar grupos de consumidores. Sirve
> para automatizar desde un script lo que en la consola se hace a mano.

---

## 5:35 — Métricas y supervisión · 62 s · **15%**

**En pantalla**: Kafka UI → **Consumers**, con los tres grupos y su lag.
Después entrar en uno para ver la asignación de particiones.

> Estos son los tres grupos de consumidores, y la columna que importa es el
> retraso.
>
> El retraso es la diferencia entre el último offset escrito en la partición y
> el último que el grupo dio por procesado. Dicho de otro modo: cuántos
> mensajes hay publicados que ese grupo todavía no leyó.
>
> Un retraso cercano a cero significa que el consumidor va al día. Un retraso
> que crece de forma sostenida avisa de que no da abasto, y avisa **antes** de
> que el problema se note en la aplicación. Por eso es la métrica que hay que
> vigilar: es la que anticipa, no la que informa cuando ya es tarde.
>
> Aquí también se ve la distribución del consumo: qué particiones tiene
> asignada cada consumidor. Ahora hay una instancia por grupo, así que cada una
> tiene las tres. Si levantara tres instancias del mismo servicio, se vería una
> partición por instancia y el trabajo repartido.
>
> Y los offsets confirmados son los que hacen que esto sea recuperable: si un
> consumidor se cae y vuelve, retoma desde el último offset que confirmó, no
> desde el principio ni perdiendo lo que no alcanzó a procesar.

---

## 6:37 — Casos de uso de streaming · 62 s · **15%**

**En pantalla**: el diagrama de los tres casos de uso, o Kafka UI con los dos
tópicos y los tres grupos a la vista.

> Definimos tres casos de uso que requieren streaming, y cada uno exige una
> configuración distinta. Esa es la parte que importa: no es que usemos Kafka
> para todo igual.
>
> **El primero es trazabilidad.** Auditoría necesita todos los eventos, en
> orden por pedido, y conservados un tiempo largo. Eso se resuelve con tres
> decisiones concretas: un grupo de consumidores propio para recibirlos todos,
> la clave de partición por pedido para que el orden se conserve, y retención
> por días.
>
> **El segundo son los indicadores.** Reportes necesita los mismos eventos,
> pero para agregar, no para registrar. Por eso va en otro grupo: los dos
> reciben todo, cada uno lleva su propio avance, y si uno se atrasa no frena al
> otro. Si compartieran grupo, cada evento iría a uno solo de los dos y la
> mitad del trabajo quedaría sin hacer.
>
> **El tercero es reconstruir estado.** Para saber quién tocó cada pedido por
> última vez no hace falta el historial completo, basta el último registro de
> cada uno. Ese es el caso que resuelve un tópico compactado: conserva el
> último mensaje por clave, así que releerlo entero reconstruye la proyección
> sin arrastrar todo el historial.
>
> Esa es la diferencia entre un tópico de eventos y uno compactado, y es la
> razón de que haya dos tópicos y no uno.

---

## 7:39 — Kafka UI · 16 s · **5%**

**En pantalla**: recorrido rápido por Brokers, Topics y Consumers.

> Todo lo que mostré se administra desde Kafka UI, levantada con Docker Compose
> junto al clúster: el estado de los brokers, los tópicos con sus particiones y
> su configuración, los mensajes uno por uno, y el retraso de cada grupo. No
> está publicada en internet, se entra por un túnel, porque una consola de
> administración sin autenticación no se expone.

---

## 7:55 — Cierre · 18 s

> En resumen: tres Zookeeper y tres brokers por quórum, dos tópicos con tres
> particiones y tres réplicas, tres grupos de consumidores para tres casos de
> uso distintos, y Kafka complementando a RabbitMQ sin tocar nada de lo que ya
> estaba. Los eventos por Kafka, los comandos por colas.

---

## Lo que queda fuera del video, y por qué

Tres cosas que podrían preguntarse y que no entran en ocho minutos. Conviene
llevarlas preparadas para la ronda de preguntas, no meterlas en la grabación.

**La caída de un broker.** Es la demostración más convincente de tolerancia a
fallos, pero cuesta cuarenta segundos bien hechos y habría que quitárselos a un
indicador. La respuesta hablada: las particiones que lideraba pasan a otro de
los que tienen réplica, y con el mínimo en dos se sigue escribiendo porque
quedan dos copias.

**El camino al tópico de mensajes muertos.** Está implementado y cubierto por
pruebas, pero forzar un fallo en vivo es frágil.

**Que los tres brokers corren en la misma instancia.** Si preguntan por
tolerancia a fallos conviene decirlo antes de que lo señalen: el clúster
tolera perder un broker, no perder la máquina. Es una limitación del Learner
Lab, y en producción cada broker iría en una instancia y una zona de
disponibilidad distintas. El quórum y la aritmética son idénticos; lo que
cambia es contra qué fallo protegen.
