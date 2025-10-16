# --- SECCIÓN 1: Almacenamiento y Mensajería para Pagos ---

resource "aws_dynamodb_table" "payments_table" {
  name         = "${var.project_name}-PaymentsTable"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "traceId"

  attribute {
    name = "traceId"
    type = "S"
  }

  tags = {
    Service = "payments"
  }
}

resource "aws_sqs_queue" "payments_dlq" {
  name = "${var.project_name}-PaymentsDLQ"
}

resource "aws_sqs_queue" "start_payment_queue" {
  name = "${var.project_name}-StartPaymentQueue"
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.payments_dlq.arn
    maxReceiveCount     = 3
  })
}

resource "aws_sqs_queue" "check_balance_queue" {
  name = "${var.project_name}-CheckBalanceQueue"
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.payments_dlq.arn
    maxReceiveCount     = 3
  })
}
  

resource "aws_sqs_queue" "transaction_queue" {
  name = "${var.project_name}-TransactionQueue"
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.payments_dlq.arn
    maxReceiveCount     = 3
  })
}

# --- SECCIÓN 2: Roles y Políticas de IAM para las Lambdas de Pago --

data "aws_iam_policy_document" "lambda_assume_role_policy" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# Rol y Política para: payment-initializer-lambda (Esta estaba bien, solo se agregan logs)
resource "aws_iam_role" "payment_initializer_lambda_role" {
  name               = "${var.project_name}-PaymentInitializerRole"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role_policy.json
}
resource "aws_iam_policy" "payment_initializer_policy" {
  name   = "${var.project_name}-PaymentInitializerPolicy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      { Action = "sqs:SendMessage", Effect = "Allow", Resource = aws_sqs_queue.start_payment_queue.arn },
      { Action = "dynamodb:GetItem", Effect = "Allow", Resource = aws_dynamodb_table.card_table.arn },
      # --- PERMISO DE LOGS AGREGADO ---
      { Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], Effect = "Allow", Resource = "arn:aws:logs:*:*:*" }
    ]
  })
}
resource "aws_iam_role_policy_attachment" "payment_initializer_attach" {
  role       = aws_iam_role.payment_initializer_lambda_role.name
  policy_arn = aws_iam_policy.payment_initializer_policy.arn
}

# Rol y Política para: payment-start-lambda (COMPLETO Y CORREGIDO)
resource "aws_iam_role" "payment_start_lambda_role" {
  name               = "${var.project_name}-PaymentStartRole"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role_policy.json
}

resource "aws_iam_policy" "payment_start_policy" {
  name = "${var.project_name}-PaymentStartPolicy"
  description = "Politica para la lambda de inicio de pago - v2"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      # Permiso para guardar el estado inicial del pago en la base de datos
      {
        Effect   = "Allow",
        Action   = "dynamodb:PutItem",
        Resource = aws_dynamodb_table.payments_table.arn
      },
      # Permiso para LEER el mensaje que la activa desde la cola anterior
      {
        Effect   = "Allow",
        Action   = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ],
        Resource = aws_sqs_queue.start_payment_queue.arn
      },
      # Permiso para ENVIAR el mensaje a la siguiente cola del proceso
      {
        Effect   = "Allow",
        Action   = "sqs:SendMessage",
        Resource = aws_sqs_queue.check_balance_queue.arn
      },
      # Permiso para escribir logs en CloudWatch
      {
        Effect   = "Allow",
        Action   = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "payment_start_attach" {
  role       = aws_iam_role.payment_start_lambda_role.name
  policy_arn = aws_iam_policy.payment_start_policy.arn
}


# Rol y Política para: payment-check-balance-lambda (CORREGIDA)
resource "aws_iam_role" "payment_check_balance_lambda_role" {
  name               = "${var.project_name}-PaymentCheckBalanceRole"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role_policy.json
}
resource "aws_iam_policy" "payment_check_balance_policy" {
  name = "${var.project_name}-PaymentCheckBalancePolicy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      { Action = ["dynamodb:GetItem", "dynamodb:UpdateItem"], Effect = "Allow", Resource = aws_dynamodb_table.payments_table.arn },
      { Action = "dynamodb:GetItem", Effect = "Allow", Resource = aws_dynamodb_table.card_table.arn },
      { Action = "sqs:SendMessage", Effect = "Allow", Resource = aws_sqs_queue.transaction_queue.arn },
      # --- BLOQUE CORREGIDO Y AGREGADO ---
      {
        Action = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"],
        Effect   = "Allow",
        Resource = aws_sqs_queue.check_balance_queue.arn # Permiso para leer de SU PROPIA cola
      },
      { Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], Effect = "Allow", Resource = "arn:aws:logs:*:*:*" }
    ]
  })
}
resource "aws_iam_role_policy_attachment" "payment_check_balance_attach" {
  role       = aws_iam_role.payment_check_balance_lambda_role.name
  policy_arn = aws_iam_policy.payment_check_balance_policy.arn
}

# Rol y Política para: payment-transaction-lambda (CORREGIDA)
resource "aws_iam_role" "payment_transaction_lambda_role" {
  name               = "${var.project_name}-PaymentTransactionRole"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role_policy.json
}
# En tu archivo terraform/main.tf

resource "aws_iam_policy" "payment_transaction_policy" {
  name = "${var.project_name}-PaymentTransactionPolicy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      # Permiso para leer y actualizar la tabla de pagos
      {
        Action   = ["dynamodb:GetItem", "dynamodb:UpdateItem"],
        Effect   = "Allow",
        Resource = aws_dynamodb_table.payments_table.arn
      },
      # Permiso para leer de SU PROPIA cola (la que la activa)
      {
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"],
        Effect   = "Allow",
        Resource = aws_sqs_queue.transaction_queue.arn
      },
      # PERMISO PARA ENVIAR a la cola de notificaciones de tu compañero
      {
        Effect   = "Allow",
        Action   = "sqs:SendMessage",
        Resource = "arn:aws:sqs:us-east-1:683104418449:flow-queue"
      },
      # Permiso para escribir logs en CloudWatch
      {
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"],
        Effect   = "Allow",
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "payment_transaction_attach" {
  role       = aws_iam_role.payment_transaction_lambda_role.name
  policy_arn = aws_iam_policy.payment_transaction_policy.arn
}

# Rol y Política para: payment-check-status-lambda (Esta estaba bien, solo se agregan logs)
resource "aws_iam_role" "payment_check_status_lambda_role" {
  name               = "${var.project_name}-PaymentCheckStatusRole"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role_policy.json
}
resource "aws_iam_policy" "payment_check_status_policy" {
  name = "${var.project_name}-PaymentCheckStatusPolicy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      { Action = "dynamodb:GetItem", Effect = "Allow", Resource = aws_dynamodb_table.payments_table.arn },
      # --- PERMISO DE LOGS AGREGADO ---
      { Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], Effect = "Allow", Resource = "arn:aws:logs:*:*:*" }
    ]
  })
}
resource "aws_iam_role_policy_attachment" "payment_check_status_attach" {
  role       = aws_iam_role.payment_check_status_lambda_role.name
  policy_arn = aws_iam_policy.payment_check_status_policy.arn
}

# --- SECCIÓN 3: Funciones Lambda de Pago ---

data "archive_file" "payment_initializer_zip" {
  type        = "zip"
  source_dir  = "../src/payment-initializer-lambda"
  output_path = "${path.module}/payment-initializer-lambda.zip"
}
resource "aws_lambda_function" "payment_initializer" {
  function_name    = "${var.project_name}-PaymentInitializer"
  filename         = data.archive_file.payment_initializer_zip.output_path
  source_code_hash = data.archive_file.payment_initializer_zip.output_base64sha256
  role             = aws_iam_role.payment_initializer_lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs20.x"
  timeout          = 15
  environment {
    variables = {
      SQS_QUEUE_URL    = aws_sqs_queue.start_payment_queue.url
      CARDS_TABLE_NAME = aws_dynamodb_table.card_table.name
    }
  }
}

data "archive_file" "payment_start_zip" {
  type        = "zip"
  source_dir  = "../src/payment-start-lambda"
  output_path = "${path.module}/payment-start-lambda.zip"
}
resource "aws_lambda_function" "payment_start" {
  function_name    = "${var.project_name}-PaymentStart"
  filename         = data.archive_file.payment_start_zip.output_path
  source_code_hash = data.archive_file.payment_start_zip.output_base64sha256
  role             = aws_iam_role.payment_start_lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs20.x"
  timeout          = 20
  environment {
    variables = {
      PAYMENTS_TABLE_NAME = aws_dynamodb_table.payments_table.name
      CHECK_BALANCE_QUEUE_URL = aws_sqs_queue.check_balance_queue.url # <-- ¡ESTA ES LA LÍNEA QUE FALTABA!
    }
  }
}

data "archive_file" "payment_check_balance_zip" {
  type        = "zip"
  source_dir  = "../src/payment-check-balance-lambda"
  output_path = "${path.module}/payment-check-balance-lambda.zip"
}
resource "aws_lambda_function" "payment_check_balance" {
  function_name    = "${var.project_name}-PaymentCheckBalance"
  filename         = data.archive_file.payment_check_balance_zip.output_path
  source_code_hash = data.archive_file.payment_check_balance_zip.output_base64sha256
  role             = aws_iam_role.payment_check_balance_lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs20.x"
  timeout          = 20
  environment {
    variables = {
      PAYMENTS_TABLE_NAME = aws_dynamodb_table.payments_table.name
      CARDS_TABLE_NAME    = aws_dynamodb_table.card_table.name
      TRANSACTION_QUEUE_URL   = aws_sqs_queue.transaction_queue.url # <-- ¡ESTA ES LA LÍNEA QUE FALTABA!
    }
  }
}

data "archive_file" "payment_transaction_zip" {
  type        = "zip"
  source_dir  = "../src/payment-transaction-lambda"
  output_path = "${path.module}/payment-transaction-lambda.zip"
}
resource "aws_lambda_function" "payment_transaction" {
  function_name    = "${var.project_name}-PaymentTransaction"
  filename         = data.archive_file.payment_transaction_zip.output_path
  source_code_hash = data.archive_file.payment_transaction_zip.output_base64sha256
  role             = aws_iam_role.payment_transaction_lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs20.x"
  timeout          = 20
  
  environment {
    variables = {
      PAYMENTS_TABLE_NAME    = aws_dynamodb_table.payments_table.name
      PURCHASE_API_URL       = "${aws_api_gateway_stage.api_stage.invoke_url}/transactions/purchase"
      # --- URL DE LA COLA DE NOTIFICACIONES --- 👇
      NOTIFICATION_QUEUE_URL = "https://sqs.us-east-1.amazonaws.com/683104418449/flow-queue"
    }
  }
}

data "archive_file" "payment_check_status_zip" {
  type        = "zip"
  source_dir  = "../src/payment-check-status-lambda"
  output_path = "${path.module}/payment-check-status-lambda.zip"
}
resource "aws_lambda_function" "payment_check_status" {
  function_name    = "${var.project_name}-PaymentCheckStatus"
  filename         = data.archive_file.payment_check_status_zip.output_path
  source_code_hash = data.archive_file.payment_check_status_zip.output_base64sha256
  role             = aws_iam_role.payment_check_status_lambda_role.arn
  handler          = "index.handler"
  runtime          = "nodejs20.x"
  timeout          = 15
  environment {
    variables = {
      PAYMENTS_TABLE_NAME = aws_dynamodb_table.payments_table.name
    }
  }
}

# --- SECCIÓN 4: API Gateway para Pagos ---

resource "aws_api_gateway_resource" "payment_resource" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_rest_api.api.root_resource_id
  path_part   = "payment"
}
# --- CONFIGURACIÓN COMPLETA PARA EL ENDPOINT /payment ---

# 1. El método POST (este ya lo tenías)
resource "aws_api_gateway_method" "payment_post_method" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.payment_resource.id
  http_method   = "POST"
  authorization = "NONE"
}

# 2. La integración del POST con tu Lambda (esta ya la tenías)
resource "aws_api_gateway_integration" "payment_post_integration" {
  rest_api_id             = aws_api_gateway_rest_api.api.id
  resource_id             = aws_api_gateway_resource.payment_resource.id
  http_method             = aws_api_gateway_method.payment_post_method.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.payment_initializer.invoke_arn
}

# --- BLOQUES FALTANTES PARA HABILITAR CORS --- 👇

# 3. El método OPTIONS para la petición de permiso (preflight)
resource "aws_api_gateway_method" "payment_options_method" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.payment_resource.id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

# 4. La integración "falsa" (MOCK) que responde al OPTIONS sin necesitar una Lambda
resource "aws_api_gateway_integration" "payment_options_integration" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  resource_id = aws_api_gateway_resource.payment_resource.id
  http_method = aws_api_gateway_method.payment_options_method.http_method
  type        = "MOCK"

  request_templates = {
    "application/json" = "{\"statusCode\": 200}"
  }
}

# 5. La definición de la respuesta del método OPTIONS
resource "aws_api_gateway_method_response" "payment_options_200" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  resource_id = aws_api_gateway_resource.payment_resource.id
  http_method = aws_api_gateway_method.payment_options_method.http_method
  status_code = "200"

  response_models = {
    "application/json" = "Empty"
  }

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = true,
    "method.response.header.Access-Control-Allow-Methods" = true,
    "method.response.header.Access-Control-Allow-Origin"  = true
  }
}

# 6. La definición de la respuesta de la integración MOCK (los headers de permiso)
resource "aws_api_gateway_integration_response" "payment_options_integration_response" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  resource_id = aws_api_gateway_resource.payment_resource.id
  http_method = aws_api_gateway_method.payment_options_method.http_method
  status_code = aws_api_gateway_method_response.payment_options_200.status_code

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token'",
    "method.response.header.Access-Control-Allow-Methods" = "'POST,OPTIONS'",
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
  }
}
resource "aws_lambda_permission" "apigw_lambda_payment_initializer" {
  statement_id  = "AllowAPIGatewayToInvokePaymentInitializer"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.payment_initializer.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/${aws_api_gateway_method.payment_post_method.http_method}${aws_api_gateway_resource.payment_resource.path}"
}

resource "aws_api_gateway_resource" "status_resource" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_rest_api.api.root_resource_id
  path_part   = "status"
}
resource "aws_api_gateway_resource" "status_by_id_resource" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_resource.status_resource.id
  path_part   = "{traceId}"
}
resource "aws_api_gateway_method" "status_get_method" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.status_by_id_resource.id
  http_method   = "GET"
  authorization = "NONE"
}
resource "aws_api_gateway_integration" "status_get_integration" {
  rest_api_id             = aws_api_gateway_rest_api.api.id
  resource_id             = aws_api_gateway_resource.status_by_id_resource.id
  http_method             = aws_api_gateway_method.status_get_method.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.payment_check_status.invoke_arn
}
resource "aws_lambda_permission" "apigw_lambda_payment_check_status" {
  statement_id  = "AllowAPIGatewayToInvokePaymentCheckStatus"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.payment_check_status.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/${aws_api_gateway_method.status_get_method.http_method}${aws_api_gateway_resource.status_resource.path}/${aws_api_gateway_resource.status_by_id_resource.path_part}"
}

# --- SECCIÓN 5: Disparadores (Triggers) de SQS ---

resource "aws_lambda_event_source_mapping" "start_payment_trigger" {
  event_source_arn = aws_sqs_queue.start_payment_queue.arn
  function_name    = aws_lambda_function.payment_start.arn
}
resource "aws_lambda_event_source_mapping" "check_balance_trigger" {
  event_source_arn = aws_sqs_queue.check_balance_queue.arn
  function_name    = aws_lambda_function.payment_check_balance.arn
}
resource "aws_lambda_event_source_mapping" "transaction_trigger" {
  event_source_arn = aws_sqs_queue.transaction_queue.arn
  function_name    = aws_lambda_function.payment_transaction.arn
}




# --- Nuevas Salidas del Microservicio de Pagos ---

output "payment_api_url" {
  description = "URL para iniciar un pago"
  value       = "${aws_api_gateway_stage.api_stage.invoke_url}/payment"
}

output "status_api_url" {
  description = "URL para consultar el estado de un pago (reemplaza {traceId})"
  value       = "${aws_api_gateway_stage.api_stage.invoke_url}/status/{traceId}"
}