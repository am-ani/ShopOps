import json
import os
import uuid
from datetime import datetime, timezone

import boto3

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")

TABLE = os.environ["TABLE_NAME"]
BUCKET = os.environ["BUCKET"]


def lambda_handler(event, context):
    record = event["Records"][0]["Sns"]
    try:
        alarm = json.loads(record["Message"])
    except (ValueError, TypeError):
        alarm = {"AlarmName": "unknown", "NewStateReason": str(record.get("Message"))}

    incident = {
        "id": str(uuid.uuid4()),
        "alarm": alarm.get("AlarmName", "unknown"),
        "state": alarm.get("NewStateValue", "UNKNOWN"),
        "reason": alarm.get("NewStateReason", ""),
        "received_at": datetime.now(timezone.utc).isoformat(),
    }

    dynamodb.Table(TABLE).put_item(Item=incident)
    s3.put_object(
        Bucket=BUCKET,
        Key=f"incidents/{incident['id']}.json",
        Body=json.dumps(incident, indent=2).encode(),
        ContentType="application/json",
    )
    print("Incident stored:", incident["id"])
    return {"status": "ok", "id": incident["id"]}
