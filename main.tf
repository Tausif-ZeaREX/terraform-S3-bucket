resource "aws_s3_bucket" "my_bucket" {
  bucket = "my-emulator-test-bucket-tausif"
}

output "bucket_id" {
  value = aws_s3_bucket.my_bucket.id
}


# EC2 instance resource
resource "aws_instance" "my_instance" {
  ami = "ami-0123456789abcdef0"
  instance_type = "t2.micro"
  availability_zone = "us-east-1a"
}

output "instance_id" {
  value = aws_instance.my_instance.id
  
}
