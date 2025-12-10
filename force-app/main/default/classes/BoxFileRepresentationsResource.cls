@RestResource(urlMapping='/file/info/*')
global with sharing class BoxFileRepresentationsResource {
    public static final String HTTP_PROTO = 'http';
    public static final String HTTPS_PROTO = 'https';
    public static final String AUTHORIZATION_HEADER = 'Authorization';
    public static final String APPLICATION_JSON_HEADER = 'application/json';
    public static final String APPLICATION_OCTET_STREAM_HEADER = 'application/octet-stream';
    public static final String LOCATION_HEADER = 'location';
    public static final String ACCESS_TOKEN_PARAM = 'access_token';
    public static final String DOWNLOAD_URL_PARAM = 'download_url';
    public static final String HTTP_METHOD = 'GET';
    public static final String CONTENT_TYPE_HEADER = 'Content-Type';
    public static final String REST_RESOURCE_APEXREST = 'services/apexrest';
    public static final String DOWNLOAD_PREFIX = 'https://dl.boxcloud.com';
    public static final String DOWNLOAD_URL_STRING = 'https://dl.boxcloud.com{0}';
    public static final String BOX_API_URL_STRING = 'https://api.box.com{0}?access_token={1}';


    @HttpGet()
    global static void handleGetRequest(){
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;

        try {
            Map<String, String> headers = request.headers;
            for(String key: headers.keySet()) {
                System.debug('Found header key: ' + key + ' and value: ' + headers.get(key));
            }

            System.debug('Found headers: ' + request.headers);
            System.debug('Found httpMethod: ' + request.httpMethod);
            System.debug('Found params: ' + request.params);
            System.debug('Found remoteAddress: ' + request.remoteAddress);
            System.debug('Found requestBody: ' + request.requestBody);
            System.debug('Found requestURI: ' + request.requestURI);
            System.debug('Found resourcePath: ' + request.resourcePath);

            Map<String, String> params = request.params;
            for(String key: params.keySet()) {
                System.debug('Found params key: ' + key + ' and value: ' + params.get(key));
            }

            
            String urlSuffix = request.requestURI.split('/file/info/api')[1];
            Boolean foundInternalFilePrefix = urlSuffix.contains('internal_files');
            String urlPrefix = foundInternalFilePrefix ? DOWNLOAD_URL_STRING : BOX_API_URL_STRING;
            String accessToken = request.params.get(ACCESS_TOKEN_PARAM);
            String fileName = request.params.get('fileName');
            System.debug('Found filename: ' + fileName);
            String endpoint = String.format(
                urlPrefix,
                new List<String>{
                    urlSuffix,
                    accessToken
                });
            
            
            // Get the file download URLs
            HttpRequest httpRequest = new HttpRequest();
            httpRequest.setMethod(HTTP_METHOD);
            httpRequest.setEndpoint(endpoint);
            httpRequest.setTimeout(60000);

            if(foundInternalFilePrefix) {
                httpRequest.setHeader(AUTHORIZATION_HEADER, 'Bearer ' + accessToken);
            }
    
            Http http = new Http();
            HttpResponse httpResponse = http.send(httpRequest);            
            if(httpResponse.getStatusCode() == 302) {

                // Recontruct the download /content url to point to the Rest Resource URL
                String downloadURL = httpResponse.getHeader(LOCATION_HEADER);      
                String downloadURLPrefix =  URL.getCurrentRequestUrl().toString().split(REST_RESOURCE_APEXREST)[0];
                String downloadURLSuffix = downloadURL.split(DOWNLOAD_PREFIX)[1];
                downloadURLSuffix = downloadURLSuffix.replace(HTTPS_PROTO, HTTP_PROTO);
                String downloadEndpoint = String.format(
                '{0}{1}/content?{2}={3}&{4}={5}&fileName={6}',
                new List<String>{
                    downloadURLPrefix,
                    REST_RESOURCE_APEXREST,
                    ACCESS_TOKEN_PARAM,
                    accessToken,
                    DOWNLOAD_URL_PARAM,
                    downloadURLSuffix,
                    fileName
                });
                System.debug('Found redirect download endpoint: ' + downloadEndpoint);
                response.statusCode = 302;
                response.addHeader(LOCATION_HEADER, downloadEndpoint);
            }
            else if(httpResponse.getStatusCode() == 200) {    
                response.addHeader(CONTENT_TYPE_HEADER, APPLICATION_OCTET_STREAM_HEADER);
                response.statusCode = 200;
                response.responseBody = httpResponse.getBodyAsBlob();
            }
            else {
                response.statusCode = httpResponse.getStatusCode();
            }

        }
        catch (Exception e) {
            // Fallback to catch any other exceptions that may occur
            response.statusCode = 400;
        }
    }
}