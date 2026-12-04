#!/bin/bash

SG_ID="sg-008b04d2aba050800"
AMI_ID="ami-0055977a6e828a4f4"
ZONE_ID="Z04221613579PL6LZ5YV2"
DOMAIN_NAME="sandeepbaddipudi.online"



for instance in $@
do
    INSTANCE_ID=$( aws ec2 run-instances \
    --image-id $AMI_ID \
    --instance-type "t3.micro" \
    --security-group-ids $SG_ID \
    --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$instance}]" \
    --query 'Instances[0].InstanceId' \
    --output text )

    if [ $instance = "frontend" ]; then
        IP=$(
            aws ec2 describe-instances \
                        --instance-ids $INSTANCE_ID \
                        --query 'Reservations[].Instances[].PublicIpAddress' \
                        --output text
        )
        RECORD_NAME="$DOMAIN_NAME"
    else
        IP=$(
            aws ec2 describe-instances \
                        --instance-ids $INSTANCE_ID \
                        --query 'Reservations[].Instances[].PrivateIpAddress' \
                        --output text
        )
        RECORD_NAME="$instance.$DOMAIN_NAME"
    fi    
    echo "IP ADRESS: $IP"

        aws route53 change-resource-record-sets \
            --hosted-zone-id $ZONE_ID \
            --change-batch '
            {
                "Comment": "Create an A record",
                "Changes": [
                    {
                    "Action": "UPSERT",
                    "ResourceRecordSet": {
                        "Name": "'$RECORD_NAME'",
                        "Type": "A",
                        "TTL": 1,
                        "ResourceRecords": [
                        {
                            "Value": "'$IP'"
                        }
                        ]
                    }
                    }
                ]
            }' 

            echo "record updated $instance"
done

    